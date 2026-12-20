import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    property string query: ""
    property bool loading: false
    property var results: []
    property string errorText: ""
    property string completedQuery: ""
    property string activeQuery: ""
    property bool rerun: false

    function reset(): void {
        debounce.stop()
        query = ""
        loading = false
        results = []
        errorText = ""
        completedQuery = ""
    }

    function search(value: string): void {
        const trimmed = String(value ?? "").trim()
        if (trimmed.length < 2) {
            reset()
            return
        }
        if (trimmed === query) return
        query = trimmed
        loading = true
        results = []
        errorText = ""
        completedQuery = ""
        rerun = false
        debounce.restart()
    }

    function perform(): void {
        if (query.length < 2) return
        if (requestProcess.running) {
            loading = true
            rerun = true
            return
        }
        const requested = query
        activeQuery = requested
        loading = true
        errorText = ""
        requestProcess.command = [
            "curl", "--disable", "--fail", "--silent", "--show-error",
            "--connect-timeout", "4", "--max-time", "8",
            "https://geocoding-api.open-meteo.com/v1/search?name=" + encodeURIComponent(requested)
                + "&count=5&language=ru&format=json"
        ]
        requestProcess.running = true
    }

    function handleStdout(output: string): void {
        if (activeQuery !== query) return
        try {
            const parsed = JSON.parse(String(output || ""))
            const items = Array.isArray(parsed?.results) ? parsed.results : []
            const seen = ({})
            const mapped = []
            for (const item of items) {
                if (typeof item.latitude !== "number" || typeof item.longitude !== "number") continue
                const name = String(item.name || "").trim()
                if (!name) continue
                const detailParts = [item.admin1, item.country]
                    .filter(part => part && String(part).trim().length > 0)
                    .map(part => String(part).trim())
                const label = [name].concat(detailParts)
                    .filter((part, index, list) => list.indexOf(part) === index)
                    .join(", ")
                if (seen[label]) continue
                seen[label] = true
                mapped.push({
                    id: item.id ?? mapped.length,
                    name: name,
                    detail: detailParts.filter(part => part !== name).join(", "),
                    label: label,
                    latitude: item.latitude,
                    longitude: item.longitude,
                    coordinates: Number(item.latitude).toFixed(4) + "," + Number(item.longitude).toFixed(4)
                })
            }
            results = mapped
            completedQuery = activeQuery
            errorText = ""
        } catch (error) {
            results = []
            completedQuery = activeQuery
            errorText = "Не удалось загрузить варианты"
        }
    }

    function handleExit(exitCode: int): void {
        loading = false
        if (activeQuery !== query || rerun) {
            rerun = false
            if (query.length >= 2) perform()
            return
        }
        if (exitCode !== 0) {
            results = []
            completedQuery = activeQuery
            errorText = "Не удалось загрузить варианты"
        }
    }

    Timer {
        id: debounce
        interval: 260
        repeat: false
        onTriggered: root.perform()
    }

    Process {
        id: requestProcess
        stdout: StdioCollector {
            onStreamFinished: root.handleStdout(text)
        }
        onExited: (exitCode, exitStatus) => root.handleExit(exitCode)
    }
}
