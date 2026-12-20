import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    property string locationMode: "ip"
    property string locationQuery: ""
    property string locationLabel: ""
    property string resolvedLocation: ""
    property bool available: false
    property bool loading: false
    property string temperature: "—"
    property string condition: ""
    property string icon: "cloud"
    property string errorText: ""
    property real lastUpdated: 0
    property bool configReady: false
    property bool shuttingDown: false
    property string activeUrl: ""
    property bool refreshQueued: false

    readonly property string configDirectory: Quickshell.env("XDG_CONFIG_HOME")
        || (Quickshell.env("HOME") + "/.config")

    function iconFor(text: string): string {
        const value = String(text || "").toLowerCase()
        if (value.includes("thunder") || value.includes("storm")) return "cloud-lightning"
        if (value.includes("snow") || value.includes("sleet") || value.includes("blizzard") || value.includes("ice")) return "cloud-snow"
        if (value.includes("rain") || value.includes("drizzle") || value.includes("shower")) return "cloud-rain"
        if (value.includes("fog") || value.includes("mist") || value.includes("haze")) return "cloud-fog"
        if (value.includes("partly")) return "cloud-sun"
        if (value.includes("cloud") || value.includes("overcast")) return "cloud"
        if (value.includes("sun") || value.includes("clear")) return "sun"
        return "cloud"
    }

    function formatTemperature(raw: string): string {
        return String(raw || "").trim().replace(/\s+/g, " ").replace(/C$/i, "").replace("°C", "°")
    }

    function formatLocation(raw: string): string {
        const value = String(raw || "").trim()
        const coordinates = value.match(/^(-?\d+(?:\.\d+)?),(-?\d+(?:\.\d+)?)$/)
        if (coordinates) return Number(coordinates[1]).toFixed(2) + ", " + Number(coordinates[2]).toFixed(2)
        return value
    }

    function parseResult(output: string): void {
        const line = String(output || "").trim()
        if (!line) return
        const parts = line.split("|")
        if (parts.length < 2) return
        const temp = formatTemperature(parts[0])
        const conditionText = parts[1].trim()
        if (!temp || !conditionText) return
        temperature = temp
        condition = conditionText
        icon = iconFor(conditionText)
        resolvedLocation = formatLocation(parts.slice(2).join("|"))
        available = true
        errorText = ""
        lastUpdated = Date.now()
    }

    function buildUrl(): string {
        if (locationMode === "manual" && locationQuery.length > 0)
            return "https://wttr.in/" + encodeURIComponent(locationQuery) + "?format=%t|%C|%l"
        return "https://wttr.in/?format=%t|%C|%l"
    }

    function clearObservation(): void {
        available = false
        temperature = "—"
        condition = ""
        resolvedLocation = ""
        icon = "cloud"
        lastUpdated = 0
    }

    function performRequest(): void {
        if (!root.configReady || root.shuttingDown) return
        if (requestProcess.running) {
            root.refreshQueued = true
            return
        }
        const url = root.buildUrl()
        root.activeUrl = url
        root.refreshQueued = false
        root.loading = true
        root.errorText = ""
        requestProcess.command = [
            "curl", "--disable", "--fail", "--silent", "--show-error",
            "--connect-timeout", "4", "--max-time", "10", url
        ]
        requestProcess.running = true
    }

    function loadConfig(): void {
        const source = configFile.text()
        if (source && source.trim().length > 0) {
            try {
                const parsed = JSON.parse(source)
                if (parsed && parsed.mode === "manual" && typeof parsed.location === "string"
                    && parsed.location.trim().length > 0) {
                    locationMode = "manual"
                    locationQuery = parsed.location.trim()
                    locationLabel = typeof parsed.label === "string" && parsed.label.trim().length > 0
                        ? parsed.label.trim() : locationQuery
                } else if (parsed && parsed.mode === "ip") {
                    locationMode = "ip"
                    locationQuery = ""
                    locationLabel = ""
                }
            } catch (error) {
                console.warn("Forma: ignoring invalid weather.json:", error)
            }
        }
        finishConfigLoad()
    }

    function finishConfigLoad(): void {
        if (root.configReady) return
        root.configReady = true
        root.performRequest()
    }

    function saveConfig(): void {
        configFile.setText(JSON.stringify({
            mode: root.locationMode,
            location: root.locationQuery,
            label: root.locationLabel
        }, null, 2) + "\n")
    }

    function setLocationByIp(): void {
        if (root.shuttingDown) return
        const alreadyIp = root.locationMode === "ip" && root.locationQuery.length === 0
        root.locationMode = "ip"
        root.locationQuery = ""
        root.locationLabel = ""
        if (alreadyIp) {
            if (!root.available && !root.loading) root.performRequest()
            return
        }
        root.clearObservation()
        root.saveConfig()
        root.performRequest()
    }

    function setManualLocation(value: string, label: string): bool {
        if (root.shuttingDown) return false
        const trimmed = String(value || "").trim()
        if (trimmed.length === 0) return false
        const display = String(label || "").trim() || trimmed
        root.locationMode = "manual"
        root.locationQuery = trimmed
        root.locationLabel = display
        root.clearObservation()
        root.saveConfig()
        root.performRequest()
        return true
    }

    function handleStdout(output: string): void {
        if (root.activeUrl !== root.buildUrl() || root.shuttingDown) return
        root.parseResult(output)
    }

    function handleExit(exitCode: int): void {
        root.loading = false
        if (root.shuttingDown) return
        if (root.activeUrl !== root.buildUrl() || root.refreshQueued) {
            root.refreshQueued = false
            root.performRequest()
            return
        }
        if (exitCode !== 0) {
            if (!root.available) {
                root.errorText = root.locationMode === "manual"
                    ? "Не удалось получить погоду для «" + root.locationQuery + "»"
                    : "Не удалось получить погоду по IP"
            }
            retryTimer.restart()
        } else if (!root.available) {
            root.errorText = "Не удалось разобрать ответ погоды"
            retryTimer.restart()
        }
    }

    Component.onCompleted: {
        Quickshell.execDetached(["mkdir", "-p", root.configDirectory + "/forma"])
    }

    Component.onDestruction: shuttingDown = true

    property FileView configFile: FileView {
        path: root.configDirectory + "/forma/weather.json"
        atomicWrites: true
        printErrors: false
        onLoaded: root.loadConfig()
        onLoadFailed: root.finishConfigLoad()
    }

    Timer {
        interval: 15 * 60 * 1000
        repeat: true
        running: root.configReady
        onTriggered: root.performRequest()
    }

    Timer {
        id: retryTimer
        interval: 60 * 1000
        repeat: false
        onTriggered: root.performRequest()
    }

    Process {
        id: requestProcess
        stdout: StdioCollector {
            onStreamFinished: root.handleStdout(text)
        }
        onExited: (exitCode, exitStatus) => root.handleExit(exitCode)
    }
}
