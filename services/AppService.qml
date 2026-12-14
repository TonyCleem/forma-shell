pragma Singleton

import QtQuick
import Quickshell
import qs.config
import qs.services

// Resolves every running window on the bar's workspace to a desktop entry and
// a real system icon. Multiple windows of the same application remain separate
// entries: the dock reflects one icon per real window.
Singleton {
    id: root

    readonly property string focusedWindowAddress: CompositorService.focusedWindowAddress

    function resolveEntry(ids) {
        for (let i = 0; i < ids.length; i++) {
            const entry = DesktopEntries.heuristicLookup(ids[i]);
            if (entry)
                return entry;
        }

        const applications = DesktopEntries.applications.values || [];
        for (let i = 0; i < ids.length; i++) {
            const needle = ids[i].toLowerCase();
            for (let j = 0; j < applications.length; j++) {
                const app = applications[j];
                if (app.id && app.id.toLowerCase().startsWith(needle))
                    return app;
                if (app.startupClass && app.startupClass.toLowerCase() === needle)
                    return app;
                if (app.name && app.name.toLowerCase() === needle)
                    return app;
            }
        }
        return null;
    }

    function runningWindowsFor(screen) {
        const workspaceId = CompositorService.activeWorkspaceIdFor(screen);
        if (workspaceId < 0)
            return [];
        return windowsForWorkspace(screen, workspaceId);
    }

    function windowsForWorkspace(screen, workspaceId) {
        // Re-evaluate when the icon index completes.
        IconResolver.ready;

        const windows = CompositorService.windowsForWorkspace(screen, workspaceId);
        const result = [];

        for (let i = 0; i < windows.length; i++) {
            const window = windows[i];
            const ids = window.ids;
            const entry = resolveEntry(ids);
            const iconName = entry && entry.icon ? entry.icon : "";
            const iconSource = IconResolver.source(iconName);

            result.push({
                address: window.address,
                ids: ids,
                appId: window.appId,
                title: window.title || (entry ? entry.name : window.appId),
                iconName: iconName,
                iconSource: iconSource,
                iconRect: IconResolver.contentRect(iconName)
            });
        }
        return result;
    }

    function activateWindow(address, appId) {
        CompositorService.activateWindow(address, appId);
    }

    function moveWindowToWorkspace(address, workspaceId) {
        CompositorService.moveWindowToWorkspace(address, workspaceId);
    }

    function reorderWindow(screen, address, insertion) {
        CompositorService.reorderWindow(screen, address, insertion);
    }

    function swapWorkspaces(screen, firstId, secondId) {
        CompositorService.swapWorkspaces(screen, firstId, secondId);
    }

    function launchSearch() {
        Quickshell.execDetached(ShellConfig.launcherCommand);
    }
}
