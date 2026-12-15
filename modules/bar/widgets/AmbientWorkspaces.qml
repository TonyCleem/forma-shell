import QtQuick
import QtQml.Models
import qs.theme
import qs.services
import qs.modules.bar.components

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
    property bool activityReady: false
    property double suppressActivityUntil: 0

    // Workspaces are always shown in the compositor's own id order. Dragging a
    // workspace onto another swaps their real ids in Hyprland, so the strip
    // order and the m~N workspace-query keybindings stay in sync.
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
    Component.onCompleted: {
        syncModel();
        activityReady = true;
    }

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
        const item = slotRepeater.itemAt(index);
        return item ? item.width : Metrics.dotSize;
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

    // Drop targets need a real hit test, not the clamped hover index: a
    // pointer far outside the rail must cancel instead of snapping to an edge.
    function targetIndexAt(px) {
        if (slots.length === 0)
            return -1;
        const pad = Metrics.workspaceSpacing / 2 + 2;
        for (let i = 0; i < slots.length; i++) {
            const start = slotStartX(i);
            const end = start + slotContentWidth(i);
            if (px >= start - pad && px <= end + pad)
                return i;
        }
        return -1;
    }

    // Workspace drag state. The DragHandler lives on each slot; the Bar owns
    // the full-output ghost surface and reads these properties.
    property bool workspaceDragActive: false
    property int workspaceDragSourceId: -1
    property int workspaceDragTargetId: -1
    property var workspaceDragApps: []
    property point workspaceDragPoint: Qt.point(0, 0)

    function workspaceAppsFor(workspaceId) {
        if (workspaceId === activeWorkspaceId)
            return allWindows;
        return AppService.windowsForWorkspace(screen, workspaceId);
    }

    function startWorkspaceDrag(workspaceId, scenePosition) {
        workspaceDragSourceId = workspaceId;
        workspaceDragTargetId = -1;
        workspaceDragApps = workspaceAppsFor(workspaceId);
        workspaceDragPoint = scenePosition;
        workspaceDragActive = true;
    }

    function updateWorkspaceDrag(scenePosition) {
        workspaceDragPoint = scenePosition;
        if (!workspaceDragActive)
            return;

        const local = mapFromItem(null, scenePosition.x, scenePosition.y);
        const overBar = local.y >= -8 && local.y <= height + 8;
        const index = overBar ? targetIndexAt(local.x) : -1;
        const target = index >= 0 && index < slots.length ? slots[index] : null;
        workspaceDragTargetId = target
                                && target.id !== workspaceDragSourceId
                                ? target.id : -1;
    }

    // Window drag state: left drag moves a window to another workspace dot, or
    // reorders it inside the active capsule. The window itself stays in place
    // until the drop; the ghost follows the pointer and the tray marks the
    // insertion point.
    property bool windowDragActive: false
    property bool windowDragInside: false
    property int windowDragInsertion: -1
    property string windowDragAddress: ""
    property string windowDragAppId: ""
    property string windowDragIconSource: ""
    property rect windowDragIconRect: Qt.rect(0, 0, 0, 0)
    property point windowDragPoint: Qt.point(0, 0)
    property int windowDragTargetWs: -1

    function activeStrip() {
        if (activeIndex < 0)
            return null;
        const item = slotRepeater.itemAt(activeIndex);
        return item ? item.stripItem : null;
    }

    function findWindowIndex(address) {
        for (let i = 0; i < allWindows.length; i++) {
            if (allWindows[i].address === address)
                return i;
        }
        return -1;
    }

    function startWindowDrag(address, appId, iconSource, iconRect, scenePosition) {
        windowDragAddress = address;
        windowDragAppId = appId;
        windowDragIconSource = iconSource;
        windowDragIconRect = iconRect;
        windowDragPoint = scenePosition;
        windowDragTargetWs = -1;

        // Start on the source position so the tray does not jump before the
        // pointer has actually moved over another slot.
        const source = findWindowIndex(address);
        windowDragInside = true;
        windowDragInsertion = source >= 0
            ? Math.min(source, Math.max(0, allWindows.length - 1)) : 0;
        windowDragActive = true;
    }

    function updateWindowDrag(scenePosition) {
        windowDragPoint = scenePosition;
        if (!windowDragActive)
            return;

        windowDragTargetWs = -1;
        windowDragInsertion = -1;
        windowDragInside = false;

        const local = mapFromItem(null, scenePosition.x, scenePosition.y);
        if (local.y < -8 || local.y > height + 8)
            return;

        const item = activeIndex >= 0 ? slotRepeater.itemAt(activeIndex) : null;
        const strip = activeStrip();
        if (item && strip && strip.width > 0) {
            const left = item.x;
            const right = item.x + item.width;
            if (local.x >= left - 4 && local.x <= right + 4) {
                const point = strip.mapFromItem(null,
                                                scenePosition.x, scenePosition.y);
                windowDragInside = true;
                windowDragInsertion = strip.insertionAt(point.x);
                return;
            }
        }

        // Outside the active capsule: only inactive workspace dots are targets.
        const index = targetIndexAt(local.x);
        const target = index >= 0 && index < slots.length ? slots[index] : null;
        if (target && !target.active)
            windowDragTargetWs = target.id;
    }

    function finishWindowDrag() {
        if (windowDragActive) {
            if (windowDragTargetWs > 0 && windowDragAddress.length > 0) {
                AppService.moveWindowToWorkspace(windowDragAddress,
                                                windowDragTargetWs);
            } else if (windowDragInside && windowDragInsertion >= 0
                       && windowDragAddress.length > 0) {
                AppService.reorderWindow(screen, windowDragAddress,
                                         windowDragInsertion);
            }
        }
        resetWindowDrag();
    }

    function cancelWindowDrag() {
        resetWindowDrag();
    }

    function resetWindowDrag() {
        windowDragActive = false;
        windowDragInside = false;
        windowDragInsertion = -1;
        windowDragAddress = "";
        windowDragAppId = "";
        windowDragIconSource = "";
        windowDragIconRect = Qt.rect(0, 0, 0, 0);
        windowDragTargetWs = -1;
    }

    function finishWorkspaceDrag() {
        if (workspaceDragActive
                && workspaceDragTargetId !== -1
                && workspaceDragTargetId !== workspaceDragSourceId
                && workspaceDragSourceId > 0) {
            // Swapping ids changes per-id window counts; that is our own
            // reorder, not a background activity notification.
            suppressActivityUntil = Date.now() + 400;
            AppService.swapWorkspaces(screen, workspaceDragSourceId,
                                      workspaceDragTargetId);
        }

        workspaceDragActive = false;
        workspaceDragSourceId = -1;
        workspaceDragTargetId = -1;
        workspaceDragApps = [];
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
            const count = slot.windowCount || 0;

            if (row === -1) {
                const trigger = root.activityReady && count > 0 && !slot.active
                    && Date.now() >= root.suppressActivityUntil;
                workspaceModel.insert(i, {
                    workspaceId: slot.id,
                    occupied: slot.occupied,
                    active: slot.active,
                    windowCount: count,
                    activityPulse: trigger ? 1 : 0
                });
                continue;
            }

            const previous = workspaceModel.get(row);
            const previousCount = previous.windowCount || 0;
            let pulse = previous.activityPulse || 0;
            if (root.activityReady
                    && count !== previousCount
                    && !slot.active
                    && Date.now() >= root.suppressActivityUntil) {
                pulse++;
            }

            if (row !== i)
                workspaceModel.move(row, i, 1);

            workspaceModel.setProperty(i, "occupied", slot.occupied);
            workspaceModel.setProperty(i, "active", slot.active);
            workspaceModel.setProperty(i, "windowCount", count);
            workspaceModel.setProperty(i, "activityPulse", pulse);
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
        objectName: "ambientSlotRow"

        x: root.leftInset
        y: 0
        height: root.height
        spacing: Metrics.workspaceSpacing
        width: implicitWidth

        Repeater {
            id: slotRepeater
            model: workspaceModel

            delegate: Item {
                id: slot

                required property int index
                required property int workspaceId
                required property bool active
                required property bool occupied
                required property int windowCount
                required property int activityPulse

                property real activityGlow: 0

                function startActivityGlow() {
                    if (active || Theme.reduceMotion)
                        return;
                    riseAnimation.stop();
                    fallAnimation.stop();
                    riseAnimation.from = activityGlow;
                    riseAnimation.restart();
                }

                onActivityPulseChanged: {
                    if (activityPulse > 0)
                        startActivityGlow();
                }

                Component.onCompleted: {
                    if (activityPulse > 0)
                        startActivityGlow();
                }

                NumberAnimation {
                    id: riseAnimation
                    target: slot
                    property: "activityGlow"
                    to: 1
                    duration: Motion.workspaceActivityRise
                    easing.type: Motion.workspaceActivityRiseEasing

                    onFinished: {
                        if (slot.active || riseAnimation.running
                                || slot.activityGlow < 0.99)
                            return;
                        fallAnimation.from = 1;
                        fallAnimation.restart();
                    }
                }

                NumberAnimation {
                    id: fallAnimation
                    target: slot
                    property: "activityGlow"
                    to: 0
                    duration: Motion.workspaceActivityFall
                    easing.type: Motion.workspaceActivityFallEasing
                    onFinished: slot.activityGlow = 0
                }

                // Binding (not a copy): the active slot must follow the current
                // window list immediately. A moved-out window used to leave the
                // slot at its old four-window width, which made the capsule
                // wider than its content and pushed the icons off-grid.
                property var slotWindows: active ? root.allWindows : []

                readonly property bool hovered: root.hoveredIndex === index && !active
                readonly property bool hasWindows: slotWindows.length > 0

                onActiveChanged: {
                    if (active) {
                        riseAnimation.stop();
                        fallAnimation.stop();
                        activityGlow = 0;
                    }
                }
                readonly property bool dragSource: root.workspaceDragActive
                                                   && root.workspaceDragSourceId === workspaceId

                width: active && hasWindows ? strip.implicitWidth
                                            : Metrics.dotSize
                height: root.height
                property alias stripItem: strip
                readonly property real sourceContentOpacity: dragSource
                    ? Theme.opacityWorkspaceSource : 1

                DragHandler {
                    // The slot position is owned by the Row and the width
                    // binding. Without target: null DragHandler moves the slot
                    // itself and leaves the rail displaced after the swap.
                    target: null
                    acceptedButtons: Qt.RightButton
                    dragThreshold: 6
                    cursorShape: active ? Qt.ClosedHandCursor : Qt.OpenHandCursor

                    onActiveChanged: {
                        if (active)
                            root.startWorkspaceDrag(slot.workspaceId, centroid.scenePosition);
                        else
                            root.finishWorkspaceDrag();
                    }
                    onActiveTranslationChanged: {
                        if (active)
                            root.updateWorkspaceDrag(centroid.scenePosition);
                    }
                }

                Behavior on width {
                    NumberAnimation {
                        duration: Theme.reduceMotion ? 0 : Motion.ambientExpand
                        easing.type: Motion.ambientEasing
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
                    opacity: (slot.active && !slot.hasWindows ? 1 : 0)
                             * slot.sourceContentOpacity
                    z: 0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theme.reduceMotion ? 0 : Motion.ambientFade
                            easing.type: Motion.ambientEasing
                        }
                    }
                }

                WorkspaceActivityGlow {
                    anchors.centerIn: parent
                    level: slot.active ? 0 : slot.activityGlow
                    z: 1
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
                    opacity: (slot.active && slot.hasWindows ? 0 : 1)
                             * slot.sourceContentOpacity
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
                    dimmed: slot.dragSource
                    dragSourceAddress: root.windowDragAddress
                    reorderActive: root.windowDragInside
                    reorderIndex: root.windowDragInsertion
                    opacity: slot.active && slot.hasWindows ? 1 : 0
                    onWindowDragStarted: function(address, appId, iconSource, iconRect, position) {
                        root.startWindowDrag(address, appId, iconSource, iconRect, position);
                    }
                    onWindowDragMoved: function(position) {
                        root.updateWindowDrag(position);
                    }
                    onWindowDragFinished: function(position) {
                        root.finishWindowDrag();
                    }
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

    Canvas {
        id: workspaceDropTarget

        readonly property var targetSlot: {
            const targetId = root.workspaceDragActive
                ? root.workspaceDragTargetId
                : (root.windowDragActive ? root.windowDragTargetWs : -1);
            if (targetId < 0)
                return null;
            for (let i = 0; i < slotRepeater.count; i++) {
                const item = slotRepeater.itemAt(i);
                if (item && item.workspaceId === targetId)
                    return item;
            }
            return null;
        }
        readonly property bool railTarget: targetSlot
                                           ? targetSlot.width > Metrics.dotSize : false

        visible: !!targetSlot
        x: targetSlot ? slotRow.x + targetSlot.x
                        - (railTarget ? 0
                           : (Metrics.workspaceDropRingSize - targetSlot.width) / 2)
                     : 0
        y: targetSlot ? (railTarget
                         ? (root.height - Metrics.capsuleHeight) / 2
                         : (root.height - Metrics.workspaceDropRingSize) / 2)
                     : 0
        width: targetSlot ? (railTarget
                             ? targetSlot.width
                             : Metrics.workspaceDropRingSize) : 0
        height: targetSlot ? (railTarget
                              ? Metrics.capsuleHeight
                              : Metrics.workspaceDropRingSize) : 0
        z: 3

        onTargetSlotChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            if (!targetSlot)
                return;

            const stroke = Metrics.workspaceDropStroke;
            const inset = stroke / 2;
            ctx.strokeStyle = Theme.primary;
            ctx.lineWidth = stroke;
            ctx.setLineDash([Metrics.workspaceDropDash,
                             Metrics.workspaceDropDash]);
            ctx.fillStyle = Theme.withAlpha(Theme.primary, Theme.opacityDropFill);
            ctx.beginPath();

            if (railTarget) {
                const w = width - stroke;
                const h = height - stroke;
                const r = h / 2;
                ctx.moveTo(inset + r, inset);
                ctx.lineTo(inset + w - r, inset);
                ctx.arcTo(inset + w, inset, inset + w, inset + r, r);
                ctx.lineTo(inset + w, inset + h - r);
                ctx.arcTo(inset + w, inset + h, inset + w - r, inset + h, r);
                ctx.lineTo(inset + r, inset + h);
                ctx.arcTo(inset, inset + h, inset, inset + h - r, r);
                ctx.lineTo(inset, inset + r);
                ctx.arcTo(inset, inset, inset + r, inset, r);
            } else {
                ctx.arc(width / 2, height / 2,
                        width / 2 - inset, 0, Math.PI * 2);
            }

            ctx.fill();
            ctx.stroke();
        }
    }
}
