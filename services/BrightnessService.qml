import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    property var devices: []
    property var pending: null
    property bool shuttingDown: false
    property bool scanRunning: false

    readonly property string scanScript: "for b in /sys/class/backlight/*; do [ -d \"$b\" ] || continue; n=${b##*/}; t=$(basename \"$(readlink -f \"$b/device\" 2>/dev/null)\"); m=$(cat \"$b/max_brightness\" 2>/dev/null); v=$(cat \"$b/brightness\" 2>/dev/null); printf '%s|%s|%s|%s\\n' \"$n\" \"$t\" \"$m\" \"$v\"; done"

    function parseScan(output: string): void {
        const parsed = []
        const lines = String(output || "").split("\n")
        for (const line of lines) {
            const trimmed = line.trim()
            if (!trimmed) continue
            const parts = trimmed.split("|")
            if (parts.length < 4) continue
            const maximum = Number(parts[2])
            const current = Number(parts[3])
            if (!parts[0] || !Number.isFinite(maximum) || maximum <= 0 || !Number.isFinite(current)) continue
            parsed.push({
                name: parts[0],
                target: parts[1] || "",
                maximum: maximum,
                current: current
            })
        }
        devices = parsed
    }

    function deviceIndexFor(outputName: string): int {
        if (!outputName) return -1
        return devices.findIndex(device => device.target === outputName
            || device.target.endsWith("-" + outputName)
            || device.target.endsWith(outputName))
    }

    function deviceFor(outputName: string): var {
        const index = deviceIndexFor(outputName)
        return index >= 0 ? devices[index] : null
    }

    function availableFor(outputName: string): bool {
        const device = deviceFor(outputName)
        return device !== null && device.maximum > 0 && device.current >= 0
    }

    function percentFor(outputName: string): int {
        const device = deviceFor(outputName)
        if (!device || device.maximum <= 0 || device.current < 0) return 0
        return Math.round(100 * device.current / device.maximum)
    }

    function deviceLabelFor(outputName: string): string {
        const device = deviceFor(outputName)
        return device ? device.name : ""
    }

    function refresh(): void {
        if (root.shuttingDown || root.scanRunning) {
            if (!root.shuttingDown) refreshDelay.restart()
            return
        }
        root.scanRunning = true
        scanProcess.running = true
    }

    function setPercent(outputName: string, value: int): void {
        const device = deviceFor(outputName)
        if (!device) return
        const percent = Math.max(1, Math.min(100, Math.round(value)))
        const raw = Math.max(1, Math.min(device.maximum, Math.round(device.maximum * percent / 100)))
        pending = { device: device.name, raw: raw }
        applyDelay.restart()
    }

    Component.onCompleted: refresh()
    Component.onDestruction: shuttingDown = true

    Process {
        id: scanProcess
        command: ["sh", "-c", root.scanScript]
        stdout: StdioCollector {
            id: scanOutput
            onStreamFinished: root.parseScan(text)
        }
        onExited: {
            root.scanRunning = false
            if (root.pending && !applyDelay.running) applyDelay.restart()
        }
    }

    Timer {
        id: refreshDelay
        interval: 50
        repeat: false
        onTriggered: { if (!root.shuttingDown) root.refresh() }
    }

    Timer {
        id: applyDelay
        interval: 55
        repeat: false
        onTriggered: {
            if (root.shuttingDown || writeProcess.running) {
                if (!root.shuttingDown) applyDelay.restart()
                return
            }
            if (!root.pending) return
            const request = root.pending
            root.pending = null
            writeProcess.command = [
                "busctl", "call", "org.freedesktop.login1", "/org/freedesktop/login1/session/auto",
                "org.freedesktop.login1.Session", "SetBrightness", "ssu",
                "backlight", request.device, String(request.raw)
            ]
            writeProcess.running = true
        }
    }

    Process {
        id: writeProcess
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) console.warn("Forma: logind rejected brightness change")
            refreshDelay.restart()
            if (root.pending) applyDelay.restart()
        }
    }

    Process {
        id: udevMonitor
        running: true
        command: ["udevadm", "monitor", "--kernel", "--subsystem-match=backlight"]
        stdout: SplitParser {
            onRead: line => {
                if (line.includes(" change ") || line.includes(" add ") || line.includes(" remove "))
                    refreshDelay.restart()
            }
        }
        onExited: {
            if (!root.shuttingDown) udevRetry.restart()
        }
    }

    Timer {
        id: udevRetry
        interval: 2000
        repeat: false
        onTriggered: { if (!root.shuttingDown) udevMonitor.running = true }
    }
}
