import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import QtQml.Models
import qs.theme
import qs.components
import "../../../utils/AmbientLayout.js" as AmbientLayout

// Nested capsule for the active workspace's windows.
//
// The strip shows every window that fits in maxWidth. When even the last
// fitting cell would overflow, both side zones are reserved for overlay
// chevrons and the scrollable content gains a soft edge mask. The chevrons are
// hidden until the capsule is hovered, so they never compete with the icons or
// change the capsule width. The wheel/touchpad remains an alternative
// navigation method. Focus changes move one shared active circle and always
// auto-reveal it.
Item {
    id: root

    property var windows: []
    property string focusedAddress: ""
    property real maxWidth: 100000
    property bool activeContent: false

    property int scrollOffset: 0
    property real wheelAccum: 0
    property real wheelAngleAccum: 0
    property bool wheelGestureLocked: false
    property real contentReveal: 0
    property string syncedWindowSignature: ""

    signal windowActivated(string address, string appId)

    readonly property var layoutOptions: ({
        padding: Metrics.ambientNestedPadding,
        borderWidth: Metrics.borderWidth,
        cell: Metrics.ambientWindowCell,
        gap: Metrics.ambientWindowGap,
        edgeZone: Metrics.ambientOverflowZone
    })
    readonly property var windowLayout: AmbientLayout.layout(windows.length,
                                                              maxWidth,
                                                              layoutOptions)
    readonly property int visibleCount: windowLayout.count
    readonly property bool controls: windowLayout.controls
    readonly property int maxOffset: Math.max(0, windows.length - visibleCount)
    readonly property int step: Metrics.ambientWindowCell + Metrics.ambientWindowGap
    readonly property int listWidth: visibleCount > 0
        ? visibleCount * Metrics.ambientWindowCell
          + Math.max(0, visibleCount - 1) * Metrics.ambientWindowGap
        : 0
    readonly property real contentWidth: windowLayout.width
    readonly property real viewportInset: Metrics.ambientNestedPadding
        + Metrics.borderWidth
        + (controls ? Metrics.ambientOverflowZone : 0)
    readonly property bool canScrollLeft: controls && scrollOffset > 0
    readonly property bool canScrollRight: controls && scrollOffset < maxOffset
    readonly property bool capsuleHovered: hoverTracker.containsMouse
    readonly property int activeIndex: {
        if (focusedAddress.length === 0)
            return -1;
        for (let i = 0; i < windows.length; i++) {
            if (windows[i].address === focusedAddress)
                return i;
        }
        return -1;
    }
    readonly property bool activeVisible: activeIndex >= scrollOffset
                                          && activeIndex < scrollOffset + visibleCount
    // Keep the accent circle hidden while the capsule width is settling. The
    // content can be temporarily wider (or narrower) than the capsule during
    // expansion/collapse, which would clip the circle into a green crescent.
    readonly property bool contentFits: Math.abs(width - contentWidth) < 0.6

    implicitWidth: contentWidth
    implicitHeight: Metrics.capsuleHeight
    clip: true

    onWindowsChanged: {
        // The window array can be rebuilt with identical content when focus or
        // icon state changes. Only a structural change (added/removed window)
        // should auto-reveal the focused window; otherwise a chevron scroll
        // would immediately jump back to the active tile.
        const signature = windowAddressSignature();
        const structural = signature !== syncedWindowSignature;
        syncedWindowSignature = signature;

        syncModel();
        if (structural)
            ensureActiveVisible();
        scrollOffset = Math.min(scrollOffset, maxOffset);
    }
    onFocusedAddressChanged: ensureActiveVisible()
    onActiveIndexChanged: ensureActiveVisible()
    onVisibleCountChanged: {
        scrollOffset = Math.min(scrollOffset, maxOffset);
        ensureActiveVisible();
    }
    onMaxOffsetChanged: scrollOffset = Math.min(scrollOffset, maxOffset)
    onActiveContentChanged: contentReveal = activeContent ? 1 : 0
    Component.onCompleted: {
        syncedWindowSignature = windowAddressSignature();
        syncModel();
        ensureActiveVisible();
        contentReveal = activeContent ? 1 : 0;
    }

    Behavior on contentReveal {
        NumberAnimation {
            // Reveal late when the capsule opens (avoids a clipped active
            // circle); keep icons visible through the fade when it closes.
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

    function offsetFor(index) {
        if (index < 0 || visibleCount <= 0)
            return scrollOffset;
        if (index < scrollOffset)
            return index;
        if (index >= scrollOffset + visibleCount)
            return index - visibleCount + 1;
        return scrollOffset;
    }

    function ensureActiveVisible() {
        if (activeIndex >= 0)
            scrollOffset = Math.max(0, Math.min(maxOffset, offsetFor(activeIndex)));
    }

    // Chevron click scrolls the visible window range by exactly one position.
    // It does not change window focus: activating a window stays an explicit
    // icon click or wheel action.
    function scrollBy(direction) {
        if (!controls || direction === 0)
            return;

        scrollOffset = Math.max(0, Math.min(maxOffset,
                                            scrollOffset + direction));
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

        scrollOffset = Math.max(0, Math.min(maxOffset, offsetFor(next)));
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

    function windowAddressSignature() {
        let signature = "";
        for (let i = 0; i < windows.length; i++)
            signature += (i > 0 ? "|" : "") + windows[i].address;
        return signature;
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

    // Minimal overlay chevron. It has no surface, border or shadow: only the
    // vector stroke. The hit area is the full reserved side zone, larger than
    // the visible glyph, and never overlaps the scrollable content.
    component OverflowChevron: Item {
        id: control

        property bool pointsLeft: true
        property bool reveal: false

        signal triggered()

        width: Metrics.ambientOverflowZone
        height: Metrics.ambientOverflowHitHeight
        opacity: reveal ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.reduceMotion ? 0
                          : (control.reveal ? Motion.ambientChevronIn
                                            : Motion.ambientChevronOut)
                easing.type: Motion.ambientEasing
            }
        }

        Shape {
            anchors.centerIn: parent
            width: Metrics.ambientOverflowChevron
            height: Metrics.ambientOverflowChevron
            preferredRendererType: Shape.CurveRenderer
            antialiasing: true
            opacity: hit.containsMouse && control.reveal ? 1 : 0.72

            Behavior on opacity {
                NumberAnimation {
                    duration: Theme.reduceMotion ? 0
                              : Motion.ambientChevronHover
                    easing.type: Motion.ambientEasing
                }
            }

            ShapePath {
                strokeColor: Theme.foreground
                strokeWidth: Metrics.ambientOverflowStroke
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                startX: control.pointsLeft ? 7 : 3
                startY: 1
                PathLine { x: control.pointsLeft ? 3 : 7; y: 5 }
                PathLine { x: control.pointsLeft ? 7 : 3; y: 9 }
            }
        }

        MouseArea {
            id: hit
            anchors.fill: parent
            enabled: control.reveal
            hoverEnabled: true
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: control.triggered()
        }
    }

    Item {
        id: content

        width: root.contentWidth
        height: root.implicitHeight
        x: 0
        y: 0
        opacity: root.contentReveal

        // The active highlight is drawn in the capsule layer, not inside the
        // clipped icon viewport. That lets it fill the full 26 px inner capsule
        // (and keep the 10 px gap to the next dot) without changing the icon
        // layout, cell size, scroll math or edge mask.
        Rectangle {
            id: activeBacking

            width: Metrics.ambientActiveBackingSize
            height: width
            radius: width / 2
            x: root.viewportInset + root.activeIndex * root.step
               - root.scrollOffset * root.step
               - (width - Metrics.ambientWindowCell) / 2
            y: (Metrics.capsuleHeight - height) / 2
            color: Theme.surfacePressed
            antialiasing: true
            opacity: root.activeContent && root.activeVisible
                     && root.contentFits ? 1 : 0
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
                    // Fade in only after the capsule width settles; hide the
                    // highlight immediately while the capsule is resizing.
                    duration: Theme.reduceMotion ? 0
                              : (root.contentFits
                                 ? (root.activeContent
                                    ? Motion.ambientFade : Motion.fast)
                                 : 0)
                    easing.type: Motion.ambientEasing
                }
            }
        }

        Item {
            id: viewport

            property real leftFade: root.canScrollLeft
                                    ? Metrics.ambientOverflowFade : 0
            property real rightFade: root.canScrollRight
                                     ? Metrics.ambientOverflowFade : 0

            x: root.viewportInset
            y: 0
            width: root.listWidth
            height: Metrics.capsuleHeight
            clip: true
            // The visible pixels come from the MultiEffect below, which applies
            // the edge mask. Keeping the source item transparent but present
            // preserves icon hit-testing.
            opacity: 0

            Behavior on leftFade {
                NumberAnimation {
                    duration: Theme.reduceMotion ? 0 : Motion.ambientEdgeFade
                    easing.type: Motion.ambientEasing
                }
            }
            Behavior on rightFade {
                NumberAnimation {
                    duration: Theme.reduceMotion ? 0 : Motion.ambientEdgeFade
                    easing.type: Motion.ambientEasing
                }
            }

            Item {
                id: scroller

                width: root.windows.length > 0
                       ? root.windows.length * root.step - Metrics.ambientWindowGap
                       : 0
                height: Metrics.capsuleHeight
                x: -root.scrollOffset * root.step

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
                        enabled: index >= root.scrollOffset
                                 && index < root.scrollOffset + root.visibleCount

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

        // The edge mask is a separate alpha-only item. MultiEffect multiplies
        // the scrollable content by it; the capsule surface, border and
        // chevrons stay outside the effect.
        Item {
            id: edgeMask

            width: viewport.width
            height: viewport.height
            visible: false
            layer.enabled: true
            layer.smooth: true

            Rectangle {
                x: 0
                width: viewport.leftFade
                height: parent.height
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: 1.0; color: "white" }
                }
            }

            Rectangle {
                x: viewport.leftFade
                width: Math.max(0, viewport.width - viewport.leftFade
                                   - viewport.rightFade)
                height: parent.height
                color: "white"
            }

            Rectangle {
                x: viewport.width - viewport.rightFade
                width: viewport.rightFade
                height: parent.height
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "white" }
                    GradientStop { position: 1.0; color: "transparent" }
                }
            }
        }

        MultiEffect {
            source: viewport
            anchors.fill: viewport
            maskEnabled: true
            maskSource: edgeMask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
            autoPaddingEnabled: false
            z: 1
        }

        Item {
            id: arrowLayer

            width: root.contentWidth
            height: Metrics.capsuleHeight
            visible: root.controls
            z: 2

            OverflowChevron {
                x: Metrics.ambientNestedPadding + Metrics.borderWidth
                y: (Metrics.capsuleHeight - height) / 2
                pointsLeft: true
                reveal: root.activeContent && root.capsuleHovered
                        && root.canScrollLeft
                onTriggered: root.scrollBy(-1)
            }

            OverflowChevron {
                x: root.contentWidth - Metrics.ambientNestedPadding
                   - Metrics.borderWidth - Metrics.ambientOverflowZone
                y: (Metrics.capsuleHeight - height) / 2
                pointsLeft: false
                reveal: root.activeContent && root.capsuleHovered
                        && root.canScrollRight
                onTriggered: root.scrollBy(1)
            }
        }
    }

    // Topmost wheel target. acceptedButtons: NoButton lets clicks reach icons
    // and chevrons underneath while every wheel event is consumed by the
    // capsule. Hover tracking lives here so the chevrons reveal across the
    // whole capsule, not only over their own hit zones.
    MouseArea {
        id: hoverTracker
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        hoverEnabled: true
        cursorShape: undefined
        z: 10
        onWheel: function(wheel) {
            root.handleWheel(wheel);
        }
    }
}
