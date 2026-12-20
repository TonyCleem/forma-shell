import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    property var windows: []
    property var workspaces: []
    property var outputs: []
    property var keyboardLayoutNames: []
    property int keyboardLayoutIndex: -1
    property bool connected: false
    property bool shuttingDown: false

    readonly property var focusedOutput: outputs.find(output => output.focused) ?? outputs[0] ?? null
    readonly property string focusedOutputName: focusedOutput?.name ?? ""
    readonly property var focusedWindow: windows.find(window => window.focused) ?? null

    function handleLine(line: string): void {
        if (!line || line.trim().length === 0) return
        try {
            const event = JSON.parse(line)
            if (!event || typeof event !== "object") return
            if (event.event === "windows" && Array.isArray(event.data)) {
                windows = event.data
                connected = true
            } else if (event.event === "workspaces" && Array.isArray(event.data)) {
                workspaces = event.data
                connected = true
            } else if (event.event === "outputs" && Array.isArray(event.data)) {
                outputs = event.data
                connected = true
            } else if (event.event === "keyboard_layout" && event.data && Array.isArray(event.data.names)) {
                keyboardLayoutNames = event.data.names
                keyboardLayoutIndex = Number(event.data.current_index ?? -1)
                connected = true
            }
        } catch (error) {
            console.warn("Forma: invalid Umbriel event:", error)
        }
    }

    function workspacesFor(outputName: string): var {
        const result = workspaces.filter(workspace => workspace.output === outputName)
        result.sort((first, second) => (first.index ?? 0) - (second.index ?? 0))
        return result
    }

    function activeWorkspaceFor(outputName: string): var {
        return workspaces.find(workspace => workspace.output === outputName && workspace.active)
            ?? workspaces.find(workspace => workspace.output === outputName) ?? null
    }

    function windowsForWorkspace(workspaceId: string): var {
        if (!workspaceId) return []
        const result = windows.filter(window => window.workspace === workspaceId
            && !window.scratchpad && (!window.parent || window.parent === ""))
        result.sort(compareWindows)
        return result
    }

    function compareWindows(first: var, second: var): int {
        const firstFloat = first.floating ? 1 : 0
        const secondFloat = second.floating ? 1 : 0
        if (firstFloat !== secondFloat) return firstFloat - secondFloat
        if (!first.floating && !second.floating) {
            const column = (first.column ?? 0) - (second.column ?? 0)
            if (column !== 0) return column
            const row = (first.row ?? 0) - (second.row ?? 0)
            if (row !== 0) return row
        }
        const firstTab = first.tabbed ? (first.tab_index ?? 0) : 0
        const secondTab = second.tabbed ? (second.tab_index ?? 0) : 0
        if (firstTab !== secondTab) return firstTab - secondTab
        const x = (first.x ?? 0) - (second.x ?? 0)
        if (x !== 0) return x
        const y = (first.y ?? 0) - (second.y ?? 0)
        if (y !== 0) return y
        return String(first.id).localeCompare(String(second.id))
    }

    function runMessage(arguments: var): void {
        if (!Array.isArray(arguments) || arguments.length === 0) return
        Quickshell.execDetached(["umbriel", "msg"].concat(arguments))
    }

    function focusWindow(windowId: var): void {
        if (!windowId) return
        runMessage(["window-focus", String(windowId)])
    }

    function focusWorkspace(workspace: var): void {
        if (!workspace || !workspace.output) return
        runMessage(["workspace-switch", "--index", String(workspace.index ?? 1), "--output", String(workspace.output)])
    }

    function nextKeyboardLayout(): void {
        if (root.shuttingDown || keyboardLayoutNames.length <= 1) return
        runMessage(["keyboard-layout-next"])
    }

    Component.onDestruction: shuttingDown = true

    Process {
        id: stream
        running: true
        command: ["umbriel", "subscribe", "windows,workspaces,outputs,keyboard_layout"]
        stdout: SplitParser {
            onRead: line => root.handleLine(line)
        }
        onExited: (exitCode, exitStatus) => {
            root.connected = false
            if (!root.shuttingDown) retryTimer.restart()
        }
    }

    Timer {
        id: retryTimer
        interval: 1200
        repeat: false
        onTriggered: {
            if (!root.shuttingDown) stream.running = true
        }
    }
}
