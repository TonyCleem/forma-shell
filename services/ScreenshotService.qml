import QtQuick
import Quickshell
import Quickshell.Io
import "../core/Notifications.js" as Notifications

Scope {
    id: root

    property var notifications: null
    property string lastCopiedPath: ""
    property string lastOpenedPath: ""
    property string lastRevealedPath: ""
    property string lastEditedPath: ""
    property string lastTrashedPath: ""
    property string lastError: ""

    readonly property string homeDirectory: Quickshell.env("HOME") || ""
    readonly property string regionScriptPath: root.homeDirectory
        + "/.local/bin/screenshot-region.sh"
    readonly property string trashHelperPath: root.homeDirectory
        + "/.local/bin/forma-trash"
    // Replacing the external editor only requires changing this command (or
    // setting FORMA_IMAGE_EDITOR); the notification UI calls editImage() only.
    readonly property string editorCommand: String(Quickshell.env("FORMA_IMAGE_EDITOR") || "xdg-open")

    signal trashed(string filePath)

    function normalizePath(value: string): string {
        let path = String(value || "").trim()
        if (path.startsWith("file://")) {
            try {
                path = decodeURIComponent(path.slice(7))
            } catch (error) {
                path = path.slice(7)
            }
        }
        return path
    }

    function notifyFile(filePath: string): void {
        const path = root.normalizePath(filePath)
        if (!path || !root.notifications) return
        root.notifications.notifyScreenshot(path)
    }

    function captureRegion(): void {
        if (!root.regionScriptPath) return
        Quickshell.execDetached([root.regionScriptPath])
    }

    function copyImage(filePath: string): void {
        const path = root.normalizePath(filePath)
        if (!path || copyProcess.running) return
        copyProcess.command = ["sh", "-c", "exec wl-copy < \"$1\"", "sh", path]
        copyProcess.running = true
    }

    function openImage(filePath: string): void {
        const path = root.normalizePath(filePath)
        if (!path) return
        root.lastOpenedPath = path
        Quickshell.execDetached(["xdg-open", path])
    }

    function editImage(filePath: string): void {
        const path = root.normalizePath(filePath)
        if (!path) return
        root.lastEditedPath = path
        const command = root.editorCommand.trim()
        if (command.length === 0 || command === "xdg-open") {
            Quickshell.execDetached(["xdg-open", path])
        } else {
            Quickshell.execDetached(["sh", "-c", "exec " + command + " \"$1\"", "sh", path])
        }
    }

    function revealInFolder(filePath: string): void {
        const path = root.normalizePath(filePath)
        if (!path || revealProcess.running) return
        const slash = path.lastIndexOf("/")
        const directory = slash > 0 ? path.substring(0, slash) : "/"
        const uri = Notifications.fileUrl(path)
        const arrayArgument = "['" + uri.replace(/\\/g, "\\\\").replace(/'/g, "\\'") + "']"
        revealProcess.fallbackDirectory = directory
        revealProcess.targetPath = path
        revealProcess.command = [
            "gdbus", "call", "--session",
            "--dest", "org.freedesktop.FileManager1",
            "--object-path", "/org/freedesktop/FileManager1",
            "--method", "org.freedesktop.FileManager1.ShowItems",
            arrayArgument, ""
        ]
        revealProcess.running = true
    }

    function trashFile(filePath: string): void {
        const path = root.normalizePath(filePath)
        if (!path || trashProcess.running || trashFallbackProcess.running) return
        trashProcess.command = ["gio", "trash", "--", path]
        trashProcess.targetPath = path
        trashProcess.running = true
    }

    function finishTrash(path: string): void {
        root.lastTrashedPath = path
        root.lastError = ""
        root.trashed(path)
        if (root.notifications)
            root.notifications.dismissScreenshotForPath(path)
    }

    function statusReport(): var {
        return {
            regionScript: root.regionScriptPath,
            editor: root.editorCommand,
            lastCopiedPath: root.lastCopiedPath,
            lastOpenedPath: root.lastOpenedPath,
            lastRevealedPath: root.lastRevealedPath,
            lastEditedPath: root.lastEditedPath,
            lastTrashedPath: root.lastTrashedPath,
            lastError: root.lastError
        }
    }

    Process {
        id: copyProcess
        running: false
        stderr: StdioCollector {}
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0) {
                root.lastCopiedPath = copyProcess.command.length > 0
                    ? copyProcess.command[copyProcess.command.length - 1] : ""
                root.lastError = ""
            } else {
                root.lastError = "Не удалось скопировать изображение"
            }
        }
    }

    Process {
        id: revealProcess
        running: false
        property string fallbackDirectory: ""
        property string targetPath: ""
        stderr: StdioCollector {}
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0) {
                root.lastRevealedPath = revealProcess.targetPath
                root.lastError = ""
            } else if (revealProcess.fallbackDirectory.length > 0) {
                Quickshell.execDetached(["xdg-open", revealProcess.fallbackDirectory])
                root.lastRevealedPath = revealProcess.targetPath
            } else {
                root.lastError = "Не удалось открыть папку с изображением"
            }
        }
    }

    Process {
        id: trashProcess
        running: false
        property string targetPath: ""
        stderr: StdioCollector {
            id: trashError
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0) {
                root.finishTrash(trashProcess.targetPath)
                return
            }
            const detail = String(trashError.text || "").trim()
            if (root.trashHelperPath.length > 0) {
                trashFallbackProcess.command = ["python3", root.trashHelperPath,
                    trashProcess.targetPath]
                trashFallbackProcess.running = true
            } else {
                root.lastError = detail.length > 0 ? detail.split("\n")[0]
                    : "Не удалось переместить изображение в корзину"
                console.warn("Forma screenshot trash:", detail)
            }
        }
    }

    Process {
        id: trashFallbackProcess
        running: false
        stderr: StdioCollector {
            id: trashFallbackError
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0) {
                root.finishTrash(trashProcess.targetPath)
            } else {
                const detail = String(trashFallbackError.text || "").trim()
                root.lastError = detail.length > 0 ? detail.split("\n")[0]
                    : "Не удалось переместить изображение в корзину"
                console.warn("Forma screenshot trash fallback:", detail)
            }
        }
    }
}
