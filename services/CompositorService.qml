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

    function workspacesFor(screen) {
        // Reading the revision makes this binding update on workspace events.
        root.workspaceRevision;

        const monitor = monitorFor(screen);
        if (!monitor)
            return [];

        const activeWorkspace = monitor.activeWorkspace;
        const activeId = activeWorkspace ? activeWorkspace.id : 1;
        const monitorName = monitor.name;
        const onMonitor = HyprlandAdapter.workspaces.filter(workspace =>
            workspace.id > 0 && workspace.monitor
            && workspace.monitor.name === monitorName);
        const occupiedIds = onMonitor
            .filter(workspace => HyprlandAdapter.windowCountFor(workspace.id) > 0)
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
            creationId = emptyIds.length > 0
                ? emptyIds[0]
                : Math.max(activeId, ...occupiedIds) + 1;
        }

        const ids = Array.from(new Set([...occupiedIds, creationId])).sort((a, b) => a - b);
        return ids.map(id => {
            const workspace = onMonitor.find(item => item.id === id);
            return {
                id: id,
                name: workspace ? workspace.name : String(id),
                exists: workspace !== undefined,
                occupied: occupied.has(id),
                active: id === activeId,
                focused: id === activeId && monitor.focused
            };
        });
    }

    function activateWorkspace(id) {
        HyprlandAdapter.dispatchWorkspace(String(id));
    }

    // Every toplevel on the bar's active workspace is one dock entry.
    // Entries are ordered by the compositor's spatial position (x, then y),
    // never by launch order or by app group. Hidden windows have no meaningful
    // position, so they follow visible windows ordered by focus history.
    function runningWindowsFor(screen) {
        root.workspaceRevision;

        const monitor = monitorFor(screen);
        if (!monitor || !monitor.activeWorkspace)
            return [];

        const workspaceId = monitor.activeWorkspace.id;
        const toplevels = HyprlandAdapter.toplevels;
        const result = [];

        for (let i = 0; i < toplevels.length; i++) {
            const toplevel = toplevels[i];
            if (!toplevel.workspace || toplevel.workspace.id !== workspaceId)
                continue;

            const ipc = toplevel.lastIpcObject || {};
            const address = HyprlandAdapter.normalizeAddress(
                                toplevel.address || ipc.address || "");
            if (address.length === 0)
                continue;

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
}
