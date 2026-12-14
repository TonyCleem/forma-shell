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

    property string lastToplevelSignature: ""

    function toplevelSignature() {
        const list = root.toplevels;
        let signature = "";
        for (let i = 0; i < list.length; i++) {
            const toplevel = list[i];
            const ipc = toplevel.lastIpcObject || {};
            const at = ipc.at;
            signature += root.normalizeAddress(toplevel.address || ipc.address || "")
                       + ":" + (toplevel.workspace ? toplevel.workspace.id : -1)
                       + ":" + (at && at.length >= 2 ? at[0] : 0)
                       + "," + (at && at.length >= 2 ? at[1] : 0) + ";";
        }
        return signature;
    }

    function escapeLuaString(value) {
        return String(value).replace(/\\/g, "\\\\").replace(/"/g, "\\\"");
    }

    // Hyprland warps the pointer to the centre of the focused window by
    // default. Lua dispatches set cursor:no_warps and run in the same eval, so
    // the action takes effect immediately. The previous value is restored by a
    // short timer after the last action, which absorbs delayed scrolling warps
    // without blocking the next click.
    property string savedNoWarps: "false"

    Process {
        id: noWarpsInitial
        command: ["hyprctl", "getoption", "cursor:no_warps"]
        running: true
        stdout: StdioCollector {
            id: noWarpsInitialOut
            waitForEnd: true
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                return;
            const match = String(noWarpsInitialOut.text).match(/bool:\s*(true|false)/);
            if (match)
                root.savedNoWarps = match[1];
        }
    }

    property double noWarpsDeadline: 0

    function protectCursor(duration) {
        const until = Date.now() + duration;
        if (until > root.noWarpsDeadline)
            root.noWarpsDeadline = until;
        noWarpsRestore.interval = Math.max(1,
            Math.round(root.noWarpsDeadline - Date.now()));
        noWarpsRestore.restart();
    }

    Timer {
        id: noWarpsRestore
        repeat: false
        onTriggered: {
            root.noWarpsDeadline = 0;
            if (Hyprland.usingLua) {
                Quickshell.execDetached(["hyprctl", "eval",
                    "hl.config({ cursor = { no_warps = "
                    + root.savedNoWarps + " } })"]);
            } else {
                Quickshell.execDetached(["hyprctl", "keyword", "cursor:no_warps",
                                         root.savedNoWarps]);
            }
        }
    }

    function runFocusDispatch(dispatchArg) {
        if (!dispatchArg || dispatchArg.length === 0)
            return;

        if (Hyprland.usingLua) {
            const code = "hl.config({ cursor = { no_warps = true } }); "
                       + "hl.dispatch(" + dispatchArg + ")";
            Quickshell.execDetached(["hyprctl", "eval", code]);
            root.protectCursor(250);
            return;
        }

        if (focusProcess.running) {
            root.pendingFocusDispatch = dispatchArg;
            return;
        }
        root.executeFocusDispatch(dispatchArg);
    }

    function executeFocusDispatch(dispatchArg) {
        root.pendingFocusDispatch = "";
        const script = "prev=$(hyprctl getoption cursor:no_warps | awk '/^bool/ {print $2}'); "
                     + "hyprctl keyword cursor:no_warps true >/dev/null; "
                     + "hyprctl dispatch \"$1\" >/dev/null; "
                     + "sleep 0.15; "
                     + "hyprctl keyword cursor:no_warps ${prev:-false} >/dev/null";
        focusProcess.exec(["sh", "-c", script, "sh", dispatchArg]);
    }

    function dispatchImmediate(dispatchArg) {
        if (!dispatchArg || dispatchArg.length === 0)
            return;
        Quickshell.execDetached(["hyprctl", "dispatch", dispatchArg]);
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
            } else if (root.pendingProcessCommand.length > 0) {
                const command = root.pendingProcessCommand;
                root.pendingProcessCommand = [];
                focusProcess.exec(command);
            }
        }
    }

    // Hyprland does not emit an event for every geometry change (for example
    // when a scrolling layout shifts its windows). Debounce event-driven
    // refreshes and keep a slow fallback so dock order follows the compositor.
    Timer {
        id: toplevelRefresh
        interval: 8
        repeat: false
        onTriggered: {
            Hyprland.refreshToplevels();
            toplevelRevision.restart();
        }
    }

    // Quickshell refreshes toplevel geometry asynchronously. Bump the service
    // revision just after that so the strip binding follows a keyboard window
    // move on the next frame instead of waiting for an unrelated event. Only
    // notify when geometry/workspace actually changed, so the periodic fallback
    // cannot cause a needless rebind every tick.
    Timer {
        id: toplevelRevision
        interval: 12
        repeat: false
        onTriggered: {
            const signature = root.toplevelSignature();
            if (signature === root.lastToplevelSignature)
                return;
            root.lastToplevelSignature = signature;
            root.workspaceActivity();
        }
    }

    // Workspace id renames/removals do not always produce a compositor event
    // that Quickshell maps onto the workspace model. Refresh explicitly after
    // an id swap so the strip and m~N ordering agree.
    Timer {
        id: workspaceRefresh
        interval: 80
        repeat: false
        onTriggered: {
            Hyprland.refreshWorkspaces();
            Hyprland.refreshToplevels();
            root.workspaceActivity();
        }
    }

    Timer {
        interval: 250
        repeat: true
        running: root.toplevels.length > 0
        onTriggered: root.scheduleToplevelRefresh()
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

    function moveWindowToWorkspace(address, workspaceId) {
        const normalized = root.normalizeAddress(address);
        if (normalized.length === 0 || !workspaceId || workspaceId < 1)
            return;

        // Moving a specific window does not need focus. Dispatched directly:
        // no focus warp protection, no serialized focus queue, no pre-dispatch
        // sleep. follow = false is the Lua equivalent of
        // movetoworkspacesilent, so the bar keeps the current workspace.
        if (Hyprland.usingLua) {
            root.dispatchImmediate("hl.dsp.window.move({ workspace = \""
                                   + workspaceId + "\", window = \"address:0x"
                                   + normalized + "\", follow = false })");
        } else {
            root.dispatchImmediate("movetoworkspacesilent " + workspaceId
                                   + ",address:0x" + normalized);
        }
    }

    // Reorders one window inside its workspace by bubbling it through the
    // neighbours with the native swap dispatcher. On Hyprland 0.57 the swap
    // dispatcher accepts explicit source and target windows, so all swaps run
    // in one eval without touching focus, the cursor or the scrolling viewport.
    property var pendingProcessCommand: []

    function runProcessCommand(command) {
        if (!command || command.length === 0)
            return;
        if (focusProcess.running) {
            root.pendingProcessCommand = command;
            return;
        }
        focusProcess.exec(command);
    }

    function reorderWindow(address, targetAddresses) {
        const source = root.normalizeAddress(address);
        if (source.length === 0 || !targetAddresses || targetAddresses.length === 0)
            return;

        if (Hyprland.usingLua) {
            const calls = [];
            for (let i = 0; i < targetAddresses.length; i++) {
                const target = root.normalizeAddress(targetAddresses[i]);
                if (target.length === 0)
                    continue;
                calls.push("hl.dispatch(hl.dsp.window.swap({ window = \"address:0x"
                           + source + "\", target = \"address:0x"
                           + target + "\" }))");
            }
            if (calls.length === 0)
                return;
            // Swapping windows re-lays out the workspace and Hyprland may warp
            // the pointer to the focused window while the layout animates.
            // Keep the warp guard active until the animation has settled; the
            // focused window itself is never changed.
            const code = "hl.config({ cursor = { no_warps = true } }); "
                       + calls.join("; ");
            Quickshell.execDetached(["hyprctl", "eval", code]);
            root.protectCursor(900);
            return;
        }

        const dispatchers = ["focuswindow address:0x" + source];
        for (let i = 0; i < targetAddresses.length; i++) {
            const target = root.normalizeAddress(targetAddresses[i]);
            if (target.length > 0)
                dispatchers.push("swapwindow address:0x" + target);
        }
        const previous = root.activeWindowAddress;
        if (previous.length > 0 && previous !== source)
            dispatchers.push("focuswindow address:0x" + previous);
        const script = "prev=$(hyprctl getoption cursor:no_warps | awk '/^bool/ {print $2}'); "
                     + "hyprctl keyword cursor:no_warps true >/dev/null; "
                     + "for d in \"$@\"; do hyprctl dispatch \"$d\" >/dev/null; done; "
                     + "sleep 0.15; "
                     + "hyprctl keyword cursor:no_warps ${prev:-false} >/dev/null";
        root.runProcessCommand(["sh", "-c", script, "sh"].concat(dispatchers));
    }

    function nextTemporaryWorkspaceId() {
        let maxId = 0;
        const list = root.workspaces;
        for (let i = 0; i < list.length; i++) {
            const id = list[i].id;
            if (typeof id === "number" && id > maxId && id < 100000)
                maxId = id;
        }
        let temp = 100000 + maxId + 1;
        const taken = id => list.some(workspace => workspace.id === id);
        while (taken(temp))
            temp++;
        return temp;
    }

    // Swaps two existing workspace ids atomically through a temporary id.
    // This changes the real Hyprland workspace numbering, so m~N keybindings
    // follow the same order the strip displays. keepActiveId is the workspace
    // id that contained the focused monitor's active content before the swap;
    // it is mapped to its new id in the same eval so focus does not jump to
    // the other swapped workspace.
    function swapWorkspaceIds(firstId, secondId, keepActiveId) {
        if (!Hyprland.usingLua)
            return;
        const first = Number(firstId);
        const second = Number(secondId);
        if (!first || !second || first === second)
            return;

        const temp = root.nextTemporaryWorkspaceId();
        const calls = [
            "hl.dispatch(hl.dsp.workspace.change_id({ workspace = \""
                + first + "\", id = " + temp + " }))",
            "hl.dispatch(hl.dsp.workspace.change_id({ workspace = \""
                + second + "\", id = " + first + " }))",
            "hl.dispatch(hl.dsp.workspace.change_id({ workspace = \""
                + temp + "\", id = " + second + " }))"
        ];

        const keep = Number(keepActiveId);
        if (keep === first)
            calls.push("hl.dispatch(hl.dsp.focus({ workspace = \""
                       + second + "\" }))");
        else if (keep === second)
            calls.push("hl.dispatch(hl.dsp.focus({ workspace = \""
                       + first + "\" }))");

        const code = "hl.config({ cursor = { no_warps = true } }); "
                   + calls.join("; ");
        Quickshell.execDetached(["hyprctl", "eval", code]);
        root.protectCursor(900);
        workspaceRefresh.restart();
    }

    // Moves a workspace to the end of the existing id range on its monitor.
    // This is a rotation, not a rename to a new id: every id in the range is
    // reused, so no workspace is created or destroyed and the workspace model
    // stays stable. afterIds are the ascending ids following sourceId;
    // lastId is afterIds[#afterIds]. finalActiveId is the id that will hold
    // the focused window's workspace after the rotation.
    function moveWorkspaceToEnd(sourceId, afterIds, lastId, finalActiveId) {
        if (!Hyprland.usingLua)
            return;
        const source = Number(sourceId);
        const last = Number(lastId);
        if (!source || !last || source === last || !afterIds
                || afterIds.length === 0)
            return;

        const temp = root.nextTemporaryWorkspaceId();
        const calls = [
            "hl.dispatch(hl.dsp.workspace.change_id({ workspace = \""
                + source + "\", id = " + temp + " }))"
        ];

        let previous = source;
        for (let i = 0; i < afterIds.length; i++) {
            const id = Number(afterIds[i]);
            if (!id)
                continue;
            calls.push("hl.dispatch(hl.dsp.workspace.change_id({ workspace = \""
                       + id + "\", id = " + previous + " }))");
            previous = id;
        }
        calls.push("hl.dispatch(hl.dsp.workspace.change_id({ workspace = \""
                   + temp + "\", id = " + last + " }))");

        if (Number(finalActiveId) > 0)
            calls.push("hl.dispatch(hl.dsp.focus({ workspace = \""
                       + Number(finalActiveId) + "\" }))");

        const code = "hl.config({ cursor = { no_warps = true } }); "
                   + calls.join("; ");
        Quickshell.execDetached(["hyprctl", "eval", code]);
        root.protectCursor(900);
        workspaceRefresh.restart();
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
