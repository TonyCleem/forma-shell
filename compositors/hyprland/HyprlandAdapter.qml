pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Hyprland protocol adapter. This is the only file in the shell that talks to
// Quickshell.Hyprland. It exposes normalized data and commands; services and
// widgets never import the compositor module directly.
Singleton {
    id: root

    readonly property var workspaces: Hyprland.workspaces.values || []
    readonly property var toplevels: Hyprland.toplevels.values || []
    readonly property bool ready: Hyprland.focusedMonitor !== null

    // A window address, without the 0x prefix, is the stable identity of a
    // dock entry. HyprlandToplevel.activated is not reliable before the first
    // focus event, so activewindowv2 and the initial activewindow query are
    // authoritative for focus.
    property string activeWindowAddress: ""

    // Cursor-restoring focus requests are serialized. The focused window can
    // request a cursor warp asynchronously, so we also disable cursor:no_warps
    // for the duration of the focus dispatch and restore the previous value.
    property string pendingFocusDispatch: ""

    signal workspaceActivity()

    function normalizeAddress(address) {
        if (!address)
            return "";
        let value = String(address).toLowerCase();
        if (value.indexOf("0x") === 0)
            value = value.substring(2);
        return value;
    }

    function scheduleToplevelRefresh() {
        toplevelRefresh.restart();
    }

    function escapeLuaString(value) {
        return String(value).replace(/\\/g, "\\\\").replace(/"/g, "\\\"");
    }

    // Hyprland warps the pointer to the centre of the focused window by
    // default. Toggle cursor:no_warps for the exact duration of the dispatcher
    // and restore the user's previous value afterwards. Unlike a save/restore
    // of the cursor position this also prevents delayed warps from the scrolling
    // layout animation.
    function runFocusDispatch(dispatchArg) {
        if (focusProcess.running) {
            root.pendingFocusDispatch = dispatchArg;
            return;
        }
        root.executeFocusDispatch(dispatchArg);
    }

    function executeFocusDispatch(dispatchArg) {
        root.pendingFocusDispatch = "";
        const script = "prev=$(hyprctl getoption cursor:no_warps | awk '/^bool/ {print $2}'); "
                     + "hyprctl eval 'hl.config({ cursor = { no_warps = true } })' >/dev/null; "
                     + "sleep 0.15; "
                     + "hyprctl dispatch \"$1\" >/dev/null; "
                     + "hyprctl eval \"hl.config({ cursor = { no_warps = ${prev:-false} } })\" >/dev/null";
        focusProcess.exec(["sh", "-c", script, "sh", dispatchArg]);
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "activewindowv2") {
                try {
                    const args = event.parse(1);
                    root.activeWindowAddress = root.normalizeAddress(args[0] || "");
                } catch (e) {
                    // Malformed event: keep the last known address.
                }
                root.scheduleToplevelRefresh();
            } else if (event.name === "closewindow" || event.name === "kill") {
                try {
                    const args = event.parse(1);
                    const address = root.normalizeAddress(args[0] || "");
                    if (address.length > 0 && address === root.activeWindowAddress)
                        root.activeWindowAddress = "";
                } catch (e) {
                    // Keep the last known address on malformed events.
                }
                root.scheduleToplevelRefresh();
            } else if (event.name === "openwindow"
                       || event.name === "movewindowv2"
                       || event.name === "movewindow"
                       || event.name === "changefloatingmode"
                       || event.name === "fullscreen"
                       || event.name === "pin"
                       || event.name === "minimized"
                       || event.name === "moveintogroup"
                       || event.name === "moveoutofgroup"
                       || event.name === "togglegroup") {
                root.scheduleToplevelRefresh();
            }

            // Only changes that can alter the workspace window or its
            // occupancy rebuild the workspace model. Spatial window order is
            // refreshed separately through lastIpcObject.
            if (event.name === "workspace"
                    || event.name === "workspacev2"
                    || event.name === "createworkspace"
                    || event.name === "createworkspacev2"
                    || event.name === "destroyworkspace"
                    || event.name === "destroyworkspacev2"
                    || event.name === "moveworkspace"
                    || event.name === "moveworkspacev2"
                    || event.name === "renameworkspace"
                    || event.name === "focusedmon"
                    || event.name === "focusedmonv2"
                    || event.name === "activespecial"
                    || event.name === "activespecialv2"
                    || event.name === "openwindow"
                    || event.name === "closewindow"
                    || event.name === "kill"
                    || event.name === "movewindow"
                    || event.name === "movewindowv2")
                root.workspaceActivity();
        }
    }

    Process {
        id: initialActiveWindow
        command: ["hyprctl", "-j", "activewindow"]
        running: true
        stdout: StdioCollector {
            id: initialActiveOut
            waitForEnd: true
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                return;
            try {
                const data = JSON.parse(initialActiveOut.text);
                root.activeWindowAddress = root.normalizeAddress(data.address || "");
            } catch (e) {
                // No active window is a valid state.
            }
        }
    }

    // One-shot dispatcher runner. It serializes focus requests so the no_warps
    // toggle cannot overlap with another focus dispatch.
    Process {
        id: focusProcess
        command: []
        onExited: (exitCode, exitStatus) => {
            // ExitStatus.NormalExit === 0. A SIGTERM from a newer exec() is
            // expected during rapid clicks and must not spam the journal.
            if (exitStatus === 0 && exitCode !== 0)
                console.warn("Focus dispatcher exited with", exitCode);

            if (root.pendingFocusDispatch.length > 0) {
                const next = root.pendingFocusDispatch;
                root.pendingFocusDispatch = "";
                root.executeFocusDispatch(next);
            }
        }
    }

    // Hyprland does not emit an event for every geometry change (for example
    // when a scrolling layout shifts its windows). Debounce event-driven
    // refreshes and keep a slow fallback so dock order follows the compositor.
    Timer {
        id: toplevelRefresh
        interval: 80
        repeat: false
        onTriggered: Hyprland.refreshToplevels()
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.toplevels.length > 0
        onTriggered: Hyprland.refreshToplevels()
    }

    Timer {
        interval: 1200
        repeat: false
        running: true
        onTriggered: {
            Hyprland.refreshMonitors();
            Hyprland.refreshWorkspaces();
            Hyprland.refreshToplevels();
            root.workspaceActivity();
        }
    }

    function monitorFor(screen) {
        return Hyprland.monitorFor(screen);
    }

    function dispatchWorkspace(name) {
        if (Hyprland.usingLua) {
            root.runFocusDispatch("hl.dsp.focus({ workspace = \""
                                 + root.escapeLuaString(name) + "\" })");
        } else {
            root.runFocusDispatch("workspace " + name);
        }
    }

    function activateWindow(address, appId) {
        const normalized = root.normalizeAddress(address);

        // Use the compositor window address for a specific window. The focus
        // dispatcher runs with cursor:no_warps so the pointer stays exactly
        // where it was, even if focusing triggers a scrolling animation.
        if (normalized.length > 0) {
            if (Hyprland.usingLua) {
                root.runFocusDispatch("hl.dsp.focus({ window = \"address:0x"
                                      + normalized + "\" })");
            } else {
                root.runFocusDispatch("focuswindow address:0x" + normalized);
            }
            return;
        }

        if (appId && appId.length > 0) {
            if (Hyprland.usingLua) {
                root.runFocusDispatch("hl.dsp.focus({ window = \"class:"
                                      + root.escapeLuaString(appId) + "\" })");
            } else {
                root.runFocusDispatch("focuswindow class:" + appId);
            }
        }
    }

    function windowCountFor(workspaceId) {
        let count = 0;
        const list = root.toplevels;
        for (let i = 0; i < list.length; i++) {
            const workspace = list[i].workspace;
            if (workspace && workspace.id === workspaceId)
                count++;
        }
        return count;
    }
}
