pragma Singleton

import QtQuick
import Quickshell
import qs.config
import qs.compositors.hyprland

// Normalized compositor facade used by widgets.
// Only this service knows that workspaces are Hyprland workspaces; the UI
// receives plain workspace slots and app ids.
Singleton {
    id: root

    readonly property bool available: HyprlandAdapter.ready
    readonly property string focusedWindowAddress: HyprlandAdapter.activeWindowAddress
    property int workspaceRevision: 0

    // Short-lived optimistic state for actions initiated by the shell. Hyprland
    // reports a moved window immediately, but the spatial x/y positions used for
    // window order only settle after the layout animation (~500 ms). Applying
    // the intended order/workspace locally keeps the bar in sync on the drop
    // frame; the override expires once the compositor has caught up.
    property int optimisticRevision: 0
    property var pendingMoves: ({})
    property var pendingOrders: ({})
    property bool hasOptimisticState: false

    function noteOptimisticState() {
        let active = false;
        const now = Date.now();
        for (const address in root.pendingMoves) {
            if (root.pendingMoves[address].expires > now)
                active = true;
            else
                delete root.pendingMoves[address];
        }
        for (const workspaceId in root.pendingOrders) {
            if (root.pendingOrders[workspaceId].expires > now)
                active = true;
            else
                delete root.pendingOrders[workspaceId];
        }
        root.hasOptimisticState = active;
        root.optimisticRevision++;
        if (active)
            optimisticExpiry.restart();
    }

    Timer {
        id: optimisticExpiry
        interval: 1800
        repeat: false
        onTriggered: root.noteOptimisticState()
    }

    function pendingWorkspaceFor(address) {
        const pending = root.pendingMoves[address];
        if (pending && pending.expires > Date.now())
            return pending.ws;
        return -1;
    }

    function normalizedAddressOf(toplevel) {
        const ipc = toplevel.lastIpcObject || {};
        return HyprlandAdapter.normalizeAddress(toplevel.address || ipc.address || "");
    }

    function effectiveWorkspaceFor(toplevel) {
        const address = root.normalizedAddressOf(toplevel);
        const pending = root.pendingWorkspaceFor(address);
        if (pending >= 0)
            return pending;
        return toplevel.workspace ? toplevel.workspace.id : -1;
    }

    function windowCountFor(workspaceId) {
        let count = 0;
        const list = HyprlandAdapter.toplevels;
        for (let i = 0; i < list.length; i++) {
            if (root.effectiveWorkspaceFor(list[i]) === workspaceId)
                count++;
        }
        return count;
    }

    Connections {
        target: HyprlandAdapter
        function onWorkspaceActivity() {
            root.workspaceRevision++;
        }
    }

    function monitorFor(screen) {
        if (!screen)
            return null;
        return HyprlandAdapter.monitorFor(screen);
    }

    function monitorNameFor(screen) {
        const monitor = monitorFor(screen);
        return monitor ? monitor.name : "";
    }

    // Hyprland does not refresh monitor.activeWorkspace after an id rename
    // (change_id), while toplevel workspace ids do update. Derive the active
    // workspace of the monitor with the globally focused window from that
    // window; otherwise fall back to the compositor's active workspace.
    function focusedWindowWorkspaceId() {
        root.workspaceRevision;
        root.optimisticRevision;

        const focused = HyprlandAdapter.normalizeAddress(
                            HyprlandAdapter.activeWindowAddress);
        if (focused.length === 0)
            return -1;

        const list = HyprlandAdapter.toplevels;
        for (let i = 0; i < list.length; i++) {
            if (root.normalizedAddressOf(list[i]) === focused)
                return root.effectiveWorkspaceFor(list[i]);
        }
        return -1;
    }

    function activeWorkspaceIdFor(screen) {
        const monitor = monitorFor(screen);
        if (!monitor)
            return -1;

        const focusedWorkspace = root.focusedWindowWorkspaceId();
        if (focusedWorkspace > 0) {
            const onThisMonitor = HyprlandAdapter.workspaces.some(workspace =>
                workspace.id === focusedWorkspace && workspace.monitor
                && workspace.monitor.name === monitor.name);
            if (onThisMonitor)
                return focusedWorkspace;
        }

        return monitor.activeWorkspace ? monitor.activeWorkspace.id : -1;
    }

    function workspacesFor(screen) {
        // Reading the revisions makes this binding update on workspace events.
        root.workspaceRevision;
        root.optimisticRevision;

        const monitor = monitorFor(screen);
        if (!monitor)
            return [];

        const activeWorkspace = monitor.activeWorkspace;
        const activeId = root.activeWorkspaceIdFor(screen);
        const monitorName = monitor.name;
        const onMonitor = HyprlandAdapter.workspaces.filter(workspace =>
            workspace.id > 0 && workspace.monitor
            && workspace.monitor.name === monitorName);
        const counts = {};
        for (let i = 0; i < onMonitor.length; i++)
            counts[onMonitor[i].id] = root.windowCountFor(onMonitor[i].id);
        const occupiedIds = onMonitor
            .filter(workspace => counts[workspace.id] > 0)
            .map(workspace => workspace.id)
            .sort((a, b) => a - b);
        const occupied = new Set(occupiedIds);

        // Keep exactly one empty slot: the active workspace if it is empty,
        // otherwise the first empty workspace on this monitor, or the next ID.
        let creationId = activeId;
        if (occupied.has(activeId)) {
            const emptyIds = onMonitor
                .filter(workspace => !occupied.has(workspace.id))
                .map(workspace => workspace.id)
                .sort((a, b) => a - b);
            if (emptyIds.length > 0) {
                creationId = emptyIds[0];
            } else {
                const usedIds = new Set(
                    HyprlandAdapter.workspaces.map(workspace => workspace.id));
                let nextId = Math.max(activeId, ...occupiedIds) + 1;
                while (usedIds.has(nextId))
                    nextId++;
                creationId = nextId;
            }
        }

        const ids = Array.from(new Set([...occupiedIds, creationId])).sort((a, b) => a - b);
        return ids.map(id => {
            const workspace = onMonitor.find(item => item.id === id);
            return {
                id: id,
                name: workspace ? workspace.name : String(id),
                exists: workspace !== undefined,
                occupied: occupied.has(id),
                windowCount: counts[id] || 0,
                active: id === activeId,
                focused: id === activeId && monitor.focused
            };
        });
    }

    function activateWorkspace(id) {
        HyprlandAdapter.dispatchWorkspace(String(id));
    }

    // Every toplevel on the workspace is one dock entry. Entries are ordered by
    // the compositor's spatial position (x, then y), never by launch order or
    // by app group. Hidden windows have no meaningful position, so they follow
    // visible windows ordered by focus history.
    function runningWindowsFor(screen) {
        const activeId = root.activeWorkspaceIdFor(screen);
        if (activeId < 0)
            return [];
        return windowsForWorkspace(screen, activeId);
    }

    function windowsForWorkspace(screen, workspaceId) {
        root.workspaceRevision;
        root.optimisticRevision;

        const monitor = monitorFor(screen);
        if (!monitor || !workspaceId || workspaceId < 0)
            return [];

        const toplevels = HyprlandAdapter.toplevels;
        const result = [];

        for (let i = 0; i < toplevels.length; i++) {
            const toplevel = toplevels[i];
            const address = root.normalizedAddressOf(toplevel);
            if (address.length === 0)
                continue;
            if (root.effectiveWorkspaceFor(toplevel) !== workspaceId)
                continue;

            const ipc = toplevel.lastIpcObject || {};

            const ids = [];
            const wayland = toplevel.wayland;
            if (wayland && wayland.appId)
                ids.push(wayland.appId);

            if (ipc.class && ids.indexOf(ipc.class) === -1)
                ids.push(ipc.class);

            const at = ipc.at;
            const hasPosition = at && at.length >= 2
                                && typeof at[0] === "number"
                                && typeof at[1] === "number";

            result.push({
                address: address,
                ids: ids,
                appId: ids.length > 0 ? ids[0] : "",
                title: ipc.title || toplevel.title || "",
                x: hasPosition ? at[0] : 0,
                y: hasPosition ? at[1] : 0,
                hasPosition: hasPosition,
                hidden: ipc.mapped === false || ipc.hidden === true,
                focusHistoryID: typeof ipc.focusHistoryID === "number"
                                ? ipc.focusHistoryID : 9999
            });
        }

        result.sort(compareWindows);

        const pendingOrder = root.pendingOrders[workspaceId];
        if (pendingOrder && pendingOrder.expires > Date.now()
                && pendingOrder.order.length > 0) {
            const rank = {};
            for (let i = 0; i < pendingOrder.order.length; i++)
                rank[pendingOrder.order[i]] = i;
            result.sort((a, b) => {
                const ra = rank[a.address] !== undefined ? rank[a.address] : 100000;
                const rb = rank[b.address] !== undefined ? rank[b.address] : 100000;
                if (ra !== rb)
                    return ra - rb;
                return compareWindows(a, b);
            });
        }

        return result;
    }

    function compareAddress(a, b) {
        if (a.address < b.address)
            return -1;
        if (a.address > b.address)
            return 1;
        return 0;
    }

    function compareWindows(a, b) {
        if (a.hidden !== b.hidden)
            return a.hidden ? 1 : -1;

        if (a.hidden) {
            if (a.focusHistoryID !== b.focusHistoryID)
                return a.focusHistoryID - b.focusHistoryID;
            return compareAddress(a, b);
        }

        if (a.hasPosition !== b.hasPosition)
            return a.hasPosition ? -1 : 1;

        if (a.x !== b.x)
            return a.x - b.x;
        if (a.y !== b.y)
            return a.y - b.y;

        return compareAddress(a, b);
    }

    function activateWindow(address, appId) {
        HyprlandAdapter.activateWindow(address, appId);
    }

    function moveWindowToWorkspace(address, workspaceId) {
        const source = HyprlandAdapter.normalizeAddress(address);
        if (source.length > 0 && workspaceId > 0) {
            root.pendingMoves[source] = {
                ws: workspaceId,
                expires: Date.now() + 1800
            };
            root.noteOptimisticState();
        }
        HyprlandAdapter.moveWindowToWorkspace(address, workspaceId);
    }

    // Moves a window to a new slot in the current spatial order. The order is
    // read from the same window list the bar renders, so the drop index always
    // means the same position the user saw under the pointer.
    // Reorders workspace entries on the given monitor. Dropping onto another
    // real workspace exchanges their ids. Dropping onto the virtual empty slot
    // rotates the source to the highest existing id on the monitor, which puts
    // it just before that empty slot without creating or deleting any id.
    // The focused window's content stays focused under its new id.
    function swapWorkspaces(screen, firstId, secondId) {
        const first = Number(firstId);
        const second = Number(secondId);
        if (!first || !second || first === second)
            return;

        const monitor = monitorFor(screen);
        if (!monitor)
            return;
        const monitorName = monitor.name;
        const hasFirst = HyprlandAdapter.workspaces.some(workspace =>
            workspace.id === first && workspace.monitor
            && workspace.monitor.name === monitorName);
        const hasSecond = HyprlandAdapter.workspaces.some(workspace =>
            workspace.id === second && workspace.monitor
            && workspace.monitor.name === monitorName);
        if (!hasFirst)
            return;

        // Keep the focused window's workspace content focused. Hyprland keeps
        // the active workspace id on change_id, which would otherwise show the
        // other workspace after the drop.
        const focusedAddress = HyprlandAdapter.activeWindowAddress;
        let keepActive = -1;
        if (focusedAddress.length > 0) {
            if (windowsForWorkspace(screen, first)
                    .some(window => window.address === focusedAddress))
                keepActive = first;
            else if (hasSecond && windowsForWorkspace(screen, second)
                    .some(window => window.address === focusedAddress))
                keepActive = second;
        }

        if (hasSecond) {
            HyprlandAdapter.swapWorkspaceIds(first, second, keepActive);
            return;
        }

        const workspaces = HyprlandAdapter.workspaces
            .filter(workspace => workspace.monitor
                && workspace.monitor.name === monitorName
                && workspace.id > 0)
            .sort((a, b) => a.id - b.id);
        const fromIndex = workspaces.findIndex(workspace =>
            workspace.id === first);
        if (fromIndex < 0 || fromIndex === workspaces.length - 1)
            return;

        const after = workspaces.slice(fromIndex + 1).map(w => w.id);
        const lastId = after[after.length - 1];
        let finalActive = keepActive;
        if (keepActive === first) {
            finalActive = lastId;
        } else {
            const activeIndex = after.indexOf(keepActive);
            if (activeIndex >= 0)
                finalActive = activeIndex === 0 ? first : after[activeIndex - 1];
        }

        HyprlandAdapter.moveWorkspaceToEnd(first, after, lastId, finalActive);
    }

    function reorderWindow(screen, address, insertion) {
        const workspaceId = root.activeWorkspaceIdFor(screen);
        if (workspaceId < 0)
            return;
        const list = windowsForWorkspace(screen, workspaceId);
        const source = HyprlandAdapter.normalizeAddress(address);
        let from = -1;
        for (let i = 0; i < list.length; i++) {
            if (list[i].address === source) {
                from = i;
                break;
            }
        }
        if (from < 0)
            return;

        const remaining = list.length - 1;
        const to = Math.max(0, Math.min(insertion, remaining));
        if (to === from)
            return;

        const targets = [];
        if (to > from) {
            for (let i = from + 1; i <= to; i++)
                targets.push(list[i].address);
        } else {
            for (let i = from - 1; i >= to; i--)
                targets.push(list[i].address);
        }
        if (targets.length === 0)
            return;

        // Optimistic order for the drop frame. The address list is the full
        // window list with the source moved to its insertion slot.
        const order = list.map(window => window.address);
        order.splice(from, 1);
        order.splice(to, 0, source);
        root.pendingOrders[workspaceId] = {
            order: order,
            expires: Date.now() + 1800
        };
        root.noteOptimisticState();

        HyprlandAdapter.reorderWindow(source, targets);
    }
}
