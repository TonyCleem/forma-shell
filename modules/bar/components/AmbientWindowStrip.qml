import QtQuick
import QtQuick.Effects
import QtQml.Models
import qs.theme
import qs.components
import "../../../utils/AmbientLayout.js" as AmbientLayout

// Nested capsule for the active workspace's windows.
//
// The capsule expands to the natural width of the window row until the
// available maxWidth is reached. Beyond that boundary the same row keeps its
// fixed step and is clipped by the inner capsule: hidden windows are exposed as
// partially visible neighbours at the edges (Content Peek). There are no
// arrows, zones or extra indicators. The focused window is always scrolled
// fully into view, centred where the boundaries allow it.
Item {
    id: root

    property var windows: []
    property string focusedAddress: ""
    property real maxWidth: 100000
    property bool activeContent: false

    property real wheelAccum: 0
    property real wheelAngleAccum: 0
    property bool wheelGestureLocked: false
    property real contentReveal: 0

    signal windowActivated(string address, string appId)

    readonly property var layoutOptions: ({
        padding: Metrics.ambientNestedPadding,
        borderWidth: Metrics.borderWidth,
        cell: Metrics.ambientWindowCell,
        gap: Metrics.ambientWindowGap
    })
    readonly property int step: Metrics.ambientWindowCell + Metrics.ambientWindowGap
    readonly property int activeIndex: {
        if (focusedAddress.length === 0)
            return -1;
        for (let i = 0; i < windows.length; i++) {
            if (windows[i].address === focusedAddress)
                return i;
        }
        return -1;
    }
    readonly property var peekLayout: AmbientLayout.peekLayout(windows.length,
                                                               activeIndex,
                                                               maxWidth,
                                                               layoutOptions)
    readonly property real contentWidth: peekLayout.width
    readonly property real naturalContentWidth: windows.length > 0
        ? windows.length * step - Metrics.ambientWindowGap : 0
    readonly property real viewportInset: Metrics.ambientNestedPadding
        + Metrics.borderWidth
    readonly property real innerWidth: Math.max(0, width - viewportInset * 2)
    readonly property real scrollOffset: peekLayout.scrollOffset
    readonly property bool activeVisible: activeIndex >= 0
        && activeIndex >= peekLayout.first
        && activeIndex <= peekLayout.last
    readonly property bool contentFits: Math.abs(width - contentWidth) < 0.6

    implicitWidth: contentWidth
    implicitHeight: Metrics.capsuleHeight
    clip: true

    onWindowsChanged: syncModel()
    onActiveContentChanged: contentReveal = activeContent ? 1 : 0
    Component.onCompleted: {
        syncModel();
        contentReveal = activeContent ? 1 : 0;
    }

    Behavior on contentReveal {
        NumberAnimation {
            // Reveal late when the capsule opens (avoids a clipped active
            // backing); keep icons visible through the fade when it closes.
            duration: Theme.reduceMotion ? 0
                      : (root.activeContent ? Motion.ambientExpand
                                            : Motion.ambientFade)
            easing.type: root.activeContent ? Easing.InCubic : Easing.OutCubic
        }
    }

    ListModel {
        id: windowModel
    }

    Timer {
        id: wheelIdle
        interval: 300
        onTriggered: {
            root.wheelAccum = 0;
            root.wheelAngleAccum = 0;
            root.wheelGestureLocked = false;
        }
    }

    function stepWindow(direction) {
        if (windows.length === 0)
            return;

        let index = activeIndex;
        if (index < 0)
            index = direction > 0 ? -1 : windows.length;

        const next = Math.max(0, Math.min(windows.length - 1, index + direction));
        if (next === activeIndex)
            return;

        const window = windows[next];
        root.windowActivated(window.address, window.appId);
    }

    function findRow(address) {
        for (let i = 0; i < windowModel.count; i++) {
            if (windowModel.get(i).address === address)
                return i;
        }
        return -1;
    }

    function syncModel() {
        const source = root.windows;
        for (let i = windowModel.count - 1; i >= 0; i--) {
            const address = windowModel.get(i).address;
            let found = false;
            for (let j = 0; j < source.length; j++) {
                if (source[j].address === address) {
                    found = true;
                    break;
                }
            }
            if (!found)
                windowModel.remove(i, 1);
        }

        for (let i = 0; i < source.length; i++) {
            const window = source[i];
            const row = findRow(window.address);

            if (row === -1) {
                windowModel.insert(i, {
                    address: window.address,
                    appId: window.appId,
                    iconSource: window.iconSource,
                    iconRect: window.iconRect || Qt.rect(0, 0, 0, 0),
                    title: window.title
                });
                continue;
            }

            if (row !== i)
                windowModel.move(row, i, 1);

            windowModel.setProperty(i, "appId", window.appId);
            windowModel.setProperty(i, "iconSource", window.iconSource);
            windowModel.setProperty(i, "iconRect", window.iconRect || Qt.rect(0, 0, 0, 0));
            windowModel.setProperty(i, "title", window.title);
        }
    }

    function wheelDelta(event) {
        const px = event.pixelDelta.x;
        const py = event.pixelDelta.y;
        const ax = event.angleDelta.x;
        const ay = event.angleDelta.y;

        if (Math.abs(ax) >= 40 || Math.abs(ay) >= 40) {
            return Math.abs(ax) > Math.abs(ay)
                   ? { value: ax, angle: true }
                   : { value: ay, angle: true };
        }

        if (px !== 0 || py !== 0) {
            return Math.abs(px) > Math.abs(py)
                   ? { value: px, angle: false }
                   : { value: py, angle: false };
        }

        if (ax !== 0 || ay !== 0) {
            return Math.abs(ax) > Math.abs(ay)
                   ? { value: ax, angle: true }
                   : { value: ay, angle: true };
        }

        return { value: 0, angle: false };
    }

    function handleWheel(event) {
        if (windows.length === 0)
            return;

        const wheel = wheelDelta(event);
        if (wheel.value === 0)
            return;

        event.accepted = true;
        wheelIdle.restart();

        if (root.wheelGestureLocked)
            return;

        if (wheel.angle) {
            root.wheelAngleAccum += wheel.value;
            if (Math.abs(root.wheelAngleAccum) < 80)
                return;

            const direction = root.wheelAngleAccum > 0 ? -1 : 1;
            root.wheelAngleAccum = 0;
            root.wheelGestureLocked = true;
            root.stepWindow(direction);
            return;
        }

        root.wheelAccum += wheel.value;
        if (Math.abs(root.wheelAccum) < 18)
            return;

        const direction = root.wheelAccum > 0 ? -1 : 1;
        root.wheelAccum = 0;
        root.wheelGestureLocked = true;
        root.stepWindow(direction);
    }

    Rectangle {
        anchors.fill: parent
        radius: Math.min(width, height) / 2
        color: Theme.surfaceHover
        border.width: Metrics.borderWidth
        border.color: Theme.outline
        antialiasing: true
    }

    // Swallow clicks on the nested background so they do not activate the
    // workspace through the outer MouseArea. Icons stay above.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        hoverEnabled: false
        cursorShape: undefined
    }

    Item {
        id: content

        width: root.contentWidth
        height: root.implicitHeight
        x: 0
        y: 0
        opacity: root.contentReveal

        // The active highlight is a capsule-layer overlay, so it can fill the
        // 26 px inner capsule and keep the same 10 px gap to the next dot as
        // the window step. It follows the same continuous scroll offset.
        Rectangle {
            id: activeBacking

            width: Metrics.ambientActiveBackingSize
            height: width
            radius: width / 2
            x: root.viewportInset + root.activeIndex * root.step
               - root.scrollOffset
               - (width - Metrics.ambientWindowCell) / 2
            y: (Metrics.capsuleHeight - height) / 2
            color: Theme.surfacePressed
            antialiasing: true
            // Keep the backing visible through focus/scroll and Content Peek
            // width changes. Only the initial capsule opening waits for the
            // width to settle (contentReveal) so it cannot appear as a clipped
            // crescent.
            opacity: root.activeContent && root.activeVisible
                     && (root.contentReveal > 0.99 || root.contentFits) ? 1 : 0
            visible: opacity > 0.01
            z: 0

            Behavior on x {
                NumberAnimation {
                    duration: Theme.reduceMotion ? 0 : Motion.ambientFocus
                    easing.type: Motion.ambientEasing
                }
            }

            Behavior on opacity {
                NumberAnimation {
                    duration: Theme.reduceMotion ? 0
                              : (root.activeContent ? Motion.ambientFade
                                                    : Motion.fast)
                    easing.type: Motion.ambientEasing
                }
            }
        }

        Item {
            id: viewport

            x: root.viewportInset
            y: 0
            width: root.innerWidth
            height: Metrics.capsuleHeight
            clip: true
            // The visible pixels come from the MultiEffect below. Keeping the
            // source transparent preserves icon hit-testing.
            opacity: 0

            Item {
                id: scroller

                width: root.naturalContentWidth
                height: Metrics.capsuleHeight
                x: -root.scrollOffset

                Behavior on x {
                    NumberAnimation {
                        duration: Theme.reduceMotion ? 0 : Motion.ambientFocus
                        easing.type: Motion.ambientEasing
                    }
                }

                Repeater {
                    model: windowModel

                    delegate: Item {
                        id: tile

                        required property int index
                        required property string address
                        required property string appId
                        required property string iconSource
                        required property rect iconRect
                        required property string title

                        width: Metrics.ambientWindowCell
                        height: Metrics.capsuleHeight
                        x: index * root.step
                        // A partially visible tile is still interactive inside
                        // the clipped viewport.
                        enabled: index * root.step + width > root.scrollOffset
                                 && index * root.step < root.scrollOffset
                                                          + root.innerWidth

                        opacity: 0

                        Behavior on x {
                            NumberAnimation {
                                duration: Theme.reduceMotion ? 0 : Motion.ambientFocus
                                easing.type: Motion.ambientEasing
                            }
                        }

                        Behavior on opacity {
                            NumberAnimation {
                                duration: Theme.reduceMotion ? 0 : Motion.ambientFade
                                easing.type: Motion.ambientEasing
                            }
                        }

                        Component.onCompleted: opacity = 1

                        IconButton {
                            anchors.centerIn: parent
                            width: Metrics.ambientWindowCell
                            height: Metrics.ambientWindowCell
                            icon: "app"
                            iconSource: tile.iconSource
                            sourceRect: tile.iconRect
                            iconSize: Metrics.ambientWindowIcon
                            backgroundRadius: width / 2
                            iconColor: Theme.iconDefault
                            onClicked: root.windowActivated(tile.address,
                                                            tile.appId)
                        }
                    }
                }
            }
        }

        // Clip the scrolling content to the actual rounded inner capsule, not
        // just a rectangular viewport. The mask is the capsule shape extended
        // under the inner padding, so partially visible edge icons cannot leak
        // through the rounded corners.
        Item {
            id: capsuleMask

            width: viewport.width
            height: viewport.height
            visible: false
            layer.enabled: true
            layer.smooth: true

            Rectangle {
                x: -root.viewportInset
                y: 0
                width: viewport.width + root.viewportInset * 2
                height: Metrics.capsuleHeight
                radius: Math.min(width, height) / 2
                color: "white"
                antialiasing: true
            }
        }

        MultiEffect {
            source: viewport
            anchors.fill: viewport
            maskEnabled: true
            maskSource: capsuleMask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
            autoPaddingEnabled: false
            z: 1
        }
    }

    // Topmost wheel target. acceptedButtons: NoButton lets clicks reach the
    // icons underneath while every wheel event is consumed by the capsule.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        hoverEnabled: false
        cursorShape: undefined
        z: 10
        onWheel: function(wheel) {
            root.handleWheel(wheel);
        }
    }
}
