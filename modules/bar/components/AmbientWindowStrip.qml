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
    readonly property int windowCount: windows.length
    property string focusedAddress: ""
    property real maxWidth: 100000
    property bool activeContent: false
    property bool dimmed: false
    property string dragSourceAddress: ""
    property bool reorderActive: false
    property int reorderIndex: -1

    signal windowDragStarted(string address, string appId, string iconSource, rect iconRect, point scenePosition)
    signal windowDragMoved(point scenePosition)
    signal windowDragFinished(point scenePosition)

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
        if (windows.length === 0)
            return -1;
        if (focusedAddress.length > 0) {
            for (let i = 0; i < windows.length; i++) {
                if (windows[i].address === focusedAddress)
                    return i;
            }
        }
        // The focused window can leave the workspace (or close) one tick before
        // the compositor reports a new focus. Fall back to the first tile so
        // the capsule keeps a stable active backing and scroll position.
        return 0;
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

    // Reorder state. While a window is dragged inside the capsule, the source
    // tile is hidden, the remaining tiles shift to open a 22 px gap and the
    // dashed tray marks the insertion point. Positions follow the same fixed
    // step as the idle row, so the icons cannot overlap or drift.
    readonly property int sourceIndex: {
        if (dragSourceAddress.length === 0)
            return -1;
        for (let i = 0; i < windows.length; i++) {
            if (windows[i].address === dragSourceAddress)
                return i;
        }
        return -1;
    }
    readonly property int remainingCount: Math.max(0, windows.length
                                                   - (sourceIndex >= 0 ? 1 : 0))
    readonly property int insertion: reorderActive && sourceIndex >= 0
        ? Math.max(0, Math.min(reorderIndex, remainingCount)) : -1
    readonly property bool reorder: reorderActive && sourceIndex >= 0
                                    && windows.length > 1
    readonly property int tileCount: windowRepeater.count
    readonly property int activeVisualIndex: {
        if (activeIndex < 0)
            return -1;
        // The dragged window carries the focus highlight in the floating ghost;
        // keeping the backing at the source would leave a large empty disc.
        if (sourceIndex >= 0 && activeIndex === sourceIndex)
            return -1;
        if (!reorder)
            return activeIndex;
        const remaining = activeIndex > sourceIndex
                          ? activeIndex - 1 : activeIndex;
        return remaining < insertion ? remaining : remaining + 1;
    }

    function tileAt(index) {
        return windowRepeater.itemAt(index);
    }

    function insertionAt(px) {
        if (windows.length === 0)
            return -1;
        const contentX = px + scrollOffset - viewportInset;
        const index = Math.round((contentX - Metrics.ambientWindowCell / 2)
                                 / step);
        return Math.max(0, Math.min(remainingCount, index));
    }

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
                const rect = window.iconRect || Qt.rect(0, 0, 0, 0);
                windowModel.insert(i, {
                    address: window.address,
                    appId: window.appId,
                    iconSource: window.iconSource,
                    iconX: rect.x,
                    iconY: rect.y,
                    iconW: rect.width,
                    iconH: rect.height,
                    title: window.title
                });
                continue;
            }

            if (row !== i)
                windowModel.move(row, i, 1);

            const rect = window.iconRect || Qt.rect(0, 0, 0, 0);
            windowModel.setProperty(i, "appId", window.appId);
            windowModel.setProperty(i, "iconSource", window.iconSource);
            windowModel.setProperty(i, "iconX", rect.x);
            windowModel.setProperty(i, "iconY", rect.y);
            windowModel.setProperty(i, "iconW", rect.width);
            windowModel.setProperty(i, "iconH", rect.height);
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
        opacity: root.contentReveal * (root.dimmed ? Theme.opacityWorkspaceSource : 1)

        // The active highlight is a capsule-layer overlay, so it can fill the
        // 26 px inner capsule and keep the same 10 px gap to the next dot as
        // the window step. It follows the same continuous scroll offset.
        Rectangle {
            id: activeBacking

            width: Metrics.ambientActiveBackingSize
            height: width
            radius: width / 2
            readonly property int visualIndex: root.activeVisualIndex
            x: root.viewportInset + visualIndex * root.step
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
                     && root.activeVisualIndex >= 0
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

                Canvas {
                    id: reorderSlot

                    readonly property real slotSize: Metrics.ambientWindowCell
                    x: root.insertion * root.step
                    y: (Metrics.capsuleHeight - slotSize) / 2
                    width: slotSize
                    height: slotSize
                    visible: root.reorder
                    z: 0

                    onVisibleChanged: requestPaint()
                    onXChanged: requestPaint()

                    onPaint: {
                        const ctx = getContext("2d");
                        ctx.clearRect(0, 0, width, height);
                        if (!root.reorder)
                            return;

                        const stroke = Metrics.workspaceDropStroke;
                        ctx.strokeStyle = Theme.primary;
                        ctx.lineWidth = stroke;
                        ctx.setLineDash([Metrics.workspaceDropDash,
                                         Metrics.workspaceDropDash]);
                        ctx.fillStyle = Theme.withAlpha(Theme.primary,
                                                        Theme.opacityDropFill);
                        ctx.beginPath();
                        ctx.arc(width / 2, height / 2,
                                width / 2 - stroke / 2, 0, Math.PI * 2);
                        ctx.fill();
                        ctx.stroke();
                    }
                }

                Repeater {
                    id: windowRepeater
                    model: windowModel

                    delegate: Item {
                        id: tile

                        required property int index
                        required property string address
                        required property string appId
                        required property string iconSource
                        required property real iconX
                        required property real iconY
                        required property real iconW
                        required property real iconH
                        required property string title
                        readonly property rect iconRect: Qt.rect(iconX, iconY, iconW, iconH)

                        width: Metrics.ambientWindowCell
                        height: Metrics.capsuleHeight

                        readonly property bool dragSource: root.dragSourceAddress === tile.address
                        readonly property int remainingIndex: root.sourceIndex >= 0
                            && index > root.sourceIndex ? index - 1 : index
                        readonly property int visualIndex: !root.reorder ? index
                            : (dragSource ? root.insertion
                               : (remainingIndex < root.insertion
                                  ? remainingIndex : remainingIndex + 1))
                        x: visualIndex * root.step

                        // A partially visible tile is still interactive inside
                        // the clipped viewport. The dragged source itself is not
                        // interactive and is represented by the floating ghost.
                        enabled: !dragSource && x + width > root.scrollOffset
                                 && x < root.scrollOffset + root.innerWidth

                        opacity: dragSource ? 0 : 1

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

                        DragHandler {
                            // Never manipulate the tile directly: DragHandler's
                            // default target is the parent item, which would
                            // overwrite the x binding and leave the icon
                            // displaced/crooked after the gesture.
                            target: null
                            acceptedButtons: Qt.LeftButton
                            dragThreshold: 6
                            cursorShape: active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                            onActiveChanged: {
                                if (active)
                                    root.windowDragStarted(tile.address, tile.appId,
                                                           tile.iconSource, tile.iconRect,
                                                           centroid.scenePosition);
                                else
                                    root.windowDragFinished(centroid.scenePosition);
                            }
                            onActiveTranslationChanged: {
                                if (active)
                                    root.windowDragMoved(centroid.scenePosition);
                            }
                        }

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
                            opacity: tile.dragSource ? Theme.opacityWorkspaceSource : 1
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
