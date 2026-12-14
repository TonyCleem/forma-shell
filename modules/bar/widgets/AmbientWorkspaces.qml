import QtQuick
import QtQml.Models
import qs.theme
import qs.services
import qs.modules.bar.components
import "../../../utils/AmbientLayout.js" as AmbientLayout

// Ambient combined workspace + window capsule.
//
// The outer Row is the geometric source of truth: every slot width animates,
// but the Row recomputes positions each frame, so the gap between dots, the
// Pure Halo and the nested window capsule is always exactly the same. The outer
// capsule width follows the Row, and both edge insets are constant, so the
// active workspace position never changes the outer padding.
Rectangle {
    id: root

    required property var screen
    property real maxWidth: 100000

    property int hoveredIndex: -1
    property real wheelAccum: 0
    property real wheelAngleAccum: 0
    property bool wheelGestureLocked: false

    readonly property var slots: CompositorService.workspacesFor(screen)
    readonly property var allWindows: AppService.runningWindowsFor(screen)
    readonly property int slotCount: slots.length
    readonly property int activeIndex: {
        for (let i = 0; i < slots.length; i++) {
            if (slots[i].active)
                return i;
        }
        return -1;
    }
    readonly property int activeWorkspaceId: activeIndex >= 0
                                              ? slots[activeIndex].id : -1
    readonly property bool activeHasWindows: activeIndex >= 0
                                             && allWindows.length > 0
    // Dots and Pure Halo use the normal 11 px edge inset. When the active
    // window capsule sits at an edge, it instead follows the outer contour with
    // capsuleContourInset (3 px), so the gap to the edge matches the vertical
    // gap and the capsule no longer looks detached from the backing.
    readonly property real edgeInset: Metrics.outerPadding + Metrics.borderWidth
    property real leftInset: activeHasWindows && activeIndex === 0
                             ? Metrics.capsuleContourInset : edgeInset
    property real rightInset: activeHasWindows && activeIndex === slotCount - 1
                              ? Metrics.capsuleContourInset : edgeInset

    Behavior on leftInset {
        NumberAnimation {
            duration: Theme.reduceMotion ? 0 : Motion.ambientExpand
            easing.type: Motion.ambientEasing
        }
    }
    Behavior on rightInset {
        NumberAnimation {
            duration: Theme.reduceMotion ? 0 : Motion.ambientExpand
            easing.type: Motion.ambientEasing
        }
    }

    readonly property real fixedOtherWidth: leftInset + rightInset
        + Math.max(0, slotCount - 1) * Metrics.dotSize
        + Math.max(0, slotCount - 1) * Metrics.workspaceSpacing
    readonly property real maxNestedWidth: Math.max(0, maxWidth - fixedOtherWidth)
    readonly property var windowLayoutOptions: ({
        padding: Metrics.ambientNestedPadding,
        borderWidth: Metrics.borderWidth,
        cell: Metrics.ambientWindowCell,
        gap: Metrics.ambientWindowGap,
        edgeZone: Metrics.ambientOverflowZone
    })
    readonly property var windowLayout: AmbientLayout.layout(allWindows.length,
                                                              maxNestedWidth,
                                                              windowLayoutOptions)
    readonly property real nestedWidth: windowLayout.width

    implicitWidth: leftInset + rightInset + slotRow.implicitWidth
    implicitHeight: Metrics.ambientHeight
    width: implicitWidth
    height: Metrics.ambientHeight
    radius: height / 2
    color: Theme.surfaceVariant
    border.width: Metrics.borderWidth
    border.color: Theme.outline
    antialiasing: true
    clip: true

    onActiveWorkspaceIdChanged: hoveredIndex = -1
    onSlotsChanged: syncModel()
    Component.onCompleted: syncModel()

    ListModel {
        id: workspaceModel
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

    function slotContentWidth(index) {
        if (index < 0 || index >= slots.length)
            return Metrics.dotSize;
        if (!slots[index].active)
            return Metrics.dotSize;
        return allWindows.length > 0 ? nestedWidth : Metrics.dotSize;
    }

    function slotStartX(index) {
        let x = root.leftInset;
        for (let i = 0; i < index && i < slots.length; i++)
            x += slotContentWidth(i) + Metrics.workspaceSpacing;
        return x;
    }

    function indexAt(px) {
        if (slots.length === 0)
            return -1;

        const halfGap = Metrics.workspaceSpacing / 2;
        for (let i = 0; i < slots.length; i++) {
            const start = slotStartX(i);
            const end = start + slotContentWidth(i);
            if (px < start - halfGap)
                return Math.max(0, i - 1);
            if (px <= end + halfGap)
                return i;
        }
        return slots.length - 1;
    }

    function updateHover(px) {
        const index = indexAt(px);
        hoveredIndex = index >= 0 && !slots[index].active ? index : -1;
    }

    function findRow(workspaceId) {
        for (let i = 0; i < workspaceModel.count; i++) {
            if (workspaceModel.get(i).workspaceId === workspaceId)
                return i;
        }
        return -1;
    }

    function syncModel() {
        const next = root.slots;

        for (let i = workspaceModel.count - 1; i >= 0; i--) {
            const id = workspaceModel.get(i).workspaceId;
            let found = false;
            for (let j = 0; j < next.length; j++) {
                if (next[j].id === id) {
                    found = true;
                    break;
                }
            }
            if (!found)
                workspaceModel.remove(i, 1);
        }

        for (let i = 0; i < next.length; i++) {
            const slot = next[i];
            const row = findRow(slot.id);

            if (row === -1) {
                workspaceModel.insert(i, {
                    workspaceId: slot.id,
                    occupied: slot.occupied,
                    active: slot.active
                });
                continue;
            }

            if (row !== i)
                workspaceModel.move(row, i, 1);

            workspaceModel.setProperty(i, "occupied", slot.occupied);
            workspaceModel.setProperty(i, "active", slot.active);
        }
    }

    function stepWorkspace(direction) {
        if (slots.length === 0 || activeWorkspaceId < 0)
            return;

        let target = activeWorkspaceId + direction;
        if (activeWorkspaceId >= 1 && activeWorkspaceId <= 10) {
            if (target < 1)
                target = 10;
            else if (target > 10)
                target = 1;
        } else {
            target = Math.max(1, target);
        }
        CompositorService.activateWorkspace(target);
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
        const wheel = root.wheelDelta(event);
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
            root.stepWorkspace(direction);
            return;
        }

        root.wheelAccum += wheel.value;
        if (Math.abs(root.wheelAccum) < 24)
            return;

        const direction = root.wheelAccum > 0 ? -1 : 1;
        root.wheelAccum = 0;
        root.wheelGestureLocked = true;
        root.stepWorkspace(direction);
    }

    // Workspace interaction sits below the slots, so inactive dots and the
    // Pure Halo fall through to it while the nested capsule keeps its own
    // event handling.
    MouseArea {
        id: outerHitArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        onEntered: root.updateHover(mouseX)
        onPositionChanged: function(mouse) {
            root.updateHover(mouse.x);
        }
        onExited: root.hoveredIndex = -1
        onClicked: function(mouse) {
            const index = root.indexAt(mouse.x);
            if (index >= 0)
                CompositorService.activateWorkspace(root.slots[index].id);
        }
        onWheel: function(wheel) {
            root.handleWheel(wheel);
        }
    }

    Row {
        id: slotRow

        x: root.leftInset
        y: 0
        height: root.height
        spacing: Metrics.workspaceSpacing
        width: implicitWidth

        Repeater {
            model: workspaceModel

            delegate: Item {
                id: slot

                required property int index
                required property int workspaceId
                required property bool active
                required property bool occupied

                property var slotWindows: []

                readonly property bool hovered: root.hoveredIndex === index && !active
                readonly property bool hasWindows: slotWindows.length > 0

                width: active && hasWindows ? root.nestedWidth
                                            : Metrics.dotSize
                height: root.height

                Behavior on width {
                    NumberAnimation {
                        duration: Theme.reduceMotion ? 0 : Motion.ambientExpand
                        easing.type: Motion.ambientEasing
                    }
                }

                // Keep the last window list while the slot collapses: the old
                // capsule fades out with its icons and the dot fades in
                // underneath it, so deactivation is a cross-fade instead of an
                // empty pill. The list is refreshed while this slot is active.
                onActiveChanged: {
                    if (active)
                        slotWindows = root.allWindows;
                }
                Component.onCompleted: {
                    if (active)
                        slotWindows = root.allWindows;
                }
                Timer {
                    id: windowSync
                    interval: 0
                    repeat: false
                    onTriggered: {
                        if (slot.active)
                            slot.slotWindows = root.allWindows;
                    }
                }

                Connections {
                    target: root
                    function onAllWindowsChanged() {
                        // The window list can become empty one tick before the
                        // active flags move to the next workspace. Defer the
                        // update so a losing slot keeps its windows and can
                        // collapse into a dot without an empty pill.
                        if (slot.active)
                            windowSync.restart();
                    }
                }

                // Pure Halo: a compact solid neutral disc. It is an overlay:
                // the slot still takes exactly one dot width, so the disc cannot
                // add padding or move neighbouring workspaces.
                Rectangle {
                    id: halo

                    anchors.centerIn: parent
                    width: Metrics.ambientHaloSize
                    height: width
                    radius: width / 2
                    color: Theme.surfacePressed
                    antialiasing: true
                    opacity: slot.active && !slot.hasWindows ? 1 : 0
                    z: 0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theme.reduceMotion ? 0 : Motion.ambientFade
                            easing.type: Motion.ambientEasing
                        }
                    }
                }

                // Every workspace uses the same 8 px dot. State is expressed
                // only by contrast; the Pure Halo is the backing above.
                Rectangle {
                    id: dot

                    anchors.centerIn: parent
                    width: Metrics.dotSize
                    height: width
                    radius: width / 2
                    color: slot.active && !slot.hasWindows
                           ? Theme.foreground
                           : (slot.hovered
                              ? Theme.withAlpha(Theme.foreground,
                                                Theme.opacityHover)
                              : (slot.occupied
                                 ? Theme.withAlpha(Theme.foreground,
                                                   Theme.opacityWorkspaceOccupied)
                                 : Theme.withAlpha(Theme.foreground,
                                                   Theme.opacityWorkspaceEmpty)))
                    antialiasing: true
                    opacity: slot.active && slot.hasWindows ? 0 : 1
                    z: 1

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theme.reduceMotion ? 0 : Motion.ambientFade
                            easing.type: Motion.ambientEasing
                        }
                    }

                    Behavior on color {
                        ColorAnimation {
                            duration: Theme.reduceMotion ? 0
                                      : (slot.active ? Motion.ambientFade
                                         : (slot.hovered ? Motion.workspaceHoverIn
                                                         : Motion.workspaceHoverOut))
                            easing.type: Motion.workspaceHoverEasing
                        }
                    }
                }

                AmbientWindowStrip {
                    id: strip

                    width: parent.width
                    height: Metrics.capsuleHeight
                    anchors.verticalCenter: parent.verticalCenter
                    windows: slot.slotWindows
                    focusedAddress: AppService.focusedWindowAddress
                    maxWidth: root.maxNestedWidth
                    activeContent: slot.active && slot.hasWindows
                    enabled: slot.active
                    opacity: slot.active && slot.hasWindows ? 1 : 0
                    visible: opacity > 0.01
                    z: 2

                    onWindowActivated: function(address, appId) {
                        AppService.activateWindow(address, appId);
                    }

                    Behavior on opacity {
                        NumberAnimation {
                            // Cross-fade the nested capsule with the dot
                            // while the slot width animates, so the old shell
                            // never disappears as a hard empty pill.
                            duration: Theme.reduceMotion ? 0 : Motion.ambientFade
                            easing.type: Motion.ambientEasing
                        }
                    }
                }
            }
        }
    }
}
