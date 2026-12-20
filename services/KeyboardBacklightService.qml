import QtQuick
import Quickshell
import Quickshell.Io
import "../core/KeyboardBacklight.js" as KeyboardBacklightMath

Scope {
    id: root

    property bool shuttingDown: false
    property bool available: false
    property string deviceName: ""
    property string devicePath: ""
    property int level: 0
    property int maxLevel: 0
    property string state: "off"
    property string label: "OFF"
    property bool scanRunning: false
    property bool scanQueued: false
    property bool writeRunning: false
    property int pendingLevel: -1
    property bool hardwareEvents: false
    property string watchedPath: ""
    property bool watcherRestart: false

    readonly property int levelCount: root.maxLevel > 0 ? root.maxLevel + 1 : 0
    readonly property bool hardwareWatcherActive: hwChangedWatcher.running
    readonly property string scanScript: "for d in /sys/class/leds/*; do [ -d \"$d\" ] || continue; n=${d##*/}; case \"$n\" in *kbd_backlight*|*kbd-backlight*|*keyboard*) ;; *) continue;; esac; m=$(cat \"$d/max_brightness\" 2>/dev/null); v=$(cat \"$d/brightness\" 2>/dev/null); [ -n \"$m\" ] && [ -n \"$v\" ] || continue; h=0; [ -e \"$d/brightness_hw_changed\" ] && h=1; printf '%s|%s|%s|%s|%s\\n' \"$n\" \"$d\" \"$m\" \"$v\" \"$h\"; break; done"
    readonly property string watchScript: "import os, select, sys\npath = sys.argv[1]\nfd = os.open(path, os.O_RDONLY | os.O_NONBLOCK)\npoller = select.poll()\npoller.register(fd, select.POLLPRI | select.POLLERR | select.POLLHUP)\nwhile True:\n    events = poller.poll()\n    if not events:\n        continue\n    try:\n        os.lseek(fd, 0, os.SEEK_SET)\n        data = os.read(fd, 64)\n    except OSError:\n        sys.exit(0)\n    if not data:\n        sys.exit(0)\n    print('change', flush=True)\n"

    signal valuesChanged()

    function parseScan(output: string): void {
        let found = null
        const lines = String(output || "").split("\n")
        for (const line of lines) {
            const trimmed = line.trim()
            if (!trimmed) continue
            const parts = trimmed.split("|")
            if (parts.length < 4) continue
            const name = parts[0]
            const path = parts[1]
            const maximum = Number(parts[2])
            const current = Number(parts[3])
            if (!name || !path || !path.startsWith("/sys/class/leds/")) continue
            if (!Number.isFinite(maximum) || maximum <= 0 || !Number.isFinite(current)) continue
            found = {
                name: name,
                path: path,
                maximum: maximum,
                current: current,
                hardwareEvents: parts.length > 4 && parts[4] === "1"
            }
            break
        }
        let changed = false
        if (!found) {
            changed = root.available || root.deviceName.length > 0 || root.maxLevel > 0 || root.level > 0
            root.available = false
            root.hardwareEvents = false
            root.deviceName = ""
            root.devicePath = ""
            root.level = 0
            root.maxLevel = 0
            root.state = "off"
            root.label = "OFF"
        } else {
            const nextLevel = Math.max(0, Math.min(found.maximum, Math.round(found.current)))
            const nextState = KeyboardBacklightMath.stateFor(nextLevel, found.maximum)
            changed = !root.available
                || root.deviceName !== found.name
                || root.devicePath !== found.path
                || root.level !== nextLevel
                || root.maxLevel !== found.maximum
                || root.state !== nextState
                || root.hardwareEvents !== found.hardwareEvents
            root.available = true
            root.hardwareEvents = found.hardwareEvents
            root.deviceName = found.name
            root.devicePath = found.path
            root.maxLevel = Math.round(found.maximum)
            root.level = nextLevel
            root.state = nextState
            root.label = KeyboardBacklightMath.labelFor(nextState)
        }
        root.syncHardwareWatcher()
        if (changed) root.valuesChanged()
    }

    function syncHardwareWatcher(): void {
        const nextPath = root.available && root.hardwareEvents && root.devicePath.length > 0
            ? root.devicePath + "/brightness_hw_changed" : ""
        if (nextPath === root.watchedPath && (nextPath.length === 0 || hwChangedWatcher.running))
            return
        root.watchedPath = nextPath
        if (hwChangedWatcher.running) {
            root.watcherRestart = nextPath.length > 0
            hwChangedWatcher.running = false
        } else if (nextPath.length > 0) {
            hwChangedWatcher.command = ["python3", "-u", "-c", root.watchScript, nextPath]
            hwChangedWatcher.running = true
        }
    }

    function refresh(): void {
        if (root.shuttingDown) return
        if (root.scanRunning) {
            root.scanQueued = true
            return
        }
        root.scanQueued = false
        root.scanRunning = true
        scanProcess.running = true
    }

    function scheduleRefresh(): void {
        if (!root.shuttingDown) refreshTimer.restart()
    }

    function finishScan(): void {
        root.scanRunning = false
        if (root.scanQueued) {
            root.scanQueued = false
            root.refresh()
        }
    }

    function writeLevel(value: int): void {
        root.writeRunning = true
        root.pendingLevel = -1
        writeProcess.command = [
            "sh", "-c", "printf '%s' \"$1\" > \"$2\"", "sh",
            String(value), root.devicePath + "/brightness"
        ]
        writeProcess.running = true
    }

    function setLevel(value: int): void {
        if (!root.available || root.devicePath.length === 0) return
        const next = Math.max(0, Math.min(root.maxLevel, Math.round(value)))
        if (next === root.level) return
        if (root.writeRunning) {
            root.pendingLevel = next
            return
        }
        root.writeLevel(next)
    }

    function step(delta: int): void {
        if (!root.available) return
        root.setLevel(root.level + delta)
    }

    Component.onCompleted: root.refresh()
    Component.onDestruction: root.shuttingDown = true

    Process {
        id: scanProcess
        running: false
        command: ["sh", "-c", root.scanScript]
        stdout: StdioCollector {
            onStreamFinished: root.parseScan(text)
        }
        stderr: StdioCollector {}
        onExited: (exitCode, exitStatus) => Qt.callLater(root.finishScan)
    }

    Process {
        id: writeProcess
        running: false
        stderr: StdioCollector {
            id: writeError
        }
        onExited: (exitCode, exitStatus) => {
            root.writeRunning = false
            if (exitCode !== 0) {
                const message = String(writeError.text || "").trim()
                console.warn("Forma: keyboard backlight write failed"
                    + (message.length > 0 ? ": " + message.split("\n")[0] : ""))
            }
            if (root.pendingLevel >= 0) {
                const next = root.pendingLevel
                root.writeLevel(next)
            } else {
                root.scheduleRefresh()
            }
        }
    }

    Process {
        id: udevMonitor
        running: true
        command: ["udevadm", "monitor", "--kernel", "--subsystem-match=leds"]
        stderr: StdioCollector {}
        stdout: SplitParser {
            onRead: line => {
                if (line.includes(" change ") || line.includes(" add ")
                    || line.includes(" remove ") || line.includes(" move "))
                    root.scheduleRefresh()
            }
        }
        onExited: (exitCode, exitStatus) => {
            if (!root.shuttingDown) udevRetryTimer.restart()
        }
    }

    Timer {
        id: refreshTimer
        interval: 60
        repeat: false
        onTriggered: root.refresh()
    }

    Timer {
        id: udevRetryTimer
        interval: 2000
        repeat: false
        onTriggered: {
            if (!root.shuttingDown) udevMonitor.running = true
        }
    }

    Process {
        id: hwChangedWatcher
        running: false
        stdout: SplitParser {
            onRead: line => root.scheduleRefresh()
        }
        stderr: StdioCollector {}
        onExited: (exitCode, exitStatus) => {
            if (root.shuttingDown) return
            if (root.watcherRestart) {
                root.watcherRestart = false
                if (root.watchedPath.length > 0) {
                    hwChangedWatcher.command = ["python3", "-u", "-c", root.watchScript, root.watchedPath]
                    hwChangedWatcher.running = true
                }
                return
            }
            if (root.watchedPath.length > 0) hwRetryTimer.restart()
        }
    }

    Timer {
        id: hwRetryTimer
        interval: 1000
        repeat: false
        onTriggered: {
            if (root.shuttingDown || root.watchedPath.length === 0) return
            if (!hwChangedWatcher.running) {
                hwChangedWatcher.command = ["python3", "-u", "-c", root.watchScript, root.watchedPath]
                hwChangedWatcher.running = true
            }
        }
    }
}
