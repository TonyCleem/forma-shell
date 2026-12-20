import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    required property var battery

    property bool shuttingDown: false
    property bool upowerReadable: false
    property bool supported: false
    property bool enabled: false
    property int startThreshold: 0
    property int endThreshold: 0
    property int settingsSupported: 0
    property bool sysfsChecked: false
    property bool sysfsAvailable: false
    property int sysfsStart: 0
    property int sysfsEnd: 0
    property bool pending: false
    property bool settling: false
    property bool settleCheckPending: false
    property int verifyAttempts: 0
    property string error: ""
    property bool refreshQueued: false
    property string monitorPath: ""

    readonly property string nativePath: root.battery && root.battery.nativePath
        ? String(root.battery.nativePath) : ""
    readonly property bool validNativePath: /^[A-Za-z0-9_.:-]+$/.test(root.nativePath)
    readonly property string dbusPath: root.validNativePath
        ? "/org/freedesktop/UPower/devices/battery_" + root.nativePath : ""
    readonly property string sysfsStartPath: root.validNativePath
        ? "/sys/class/power_supply/" + root.nativePath + "/charge_control_start_threshold" : ""
    readonly property string sysfsEndPath: root.validNativePath
        ? "/sys/class/power_supply/" + root.nativePath + "/charge_control_end_threshold" : ""

    readonly property bool thresholdsVerified: {
        if (!root.upowerReadable || !root.supported) return false
        if (root.startThreshold <= 0 || root.endThreshold <= 0) return false
        if (root.startThreshold >= root.endThreshold) return false
        if (!root.sysfsAvailable) return false
        if (!root.enabled) return true
        if (root.sysfsStart === root.startThreshold
            && root.sysfsEnd === root.endThreshold) return true
        // UPower briefly keeps the previous full-charge values while toggling.
        if (root.pending || root.settling) return true
        return false
    }
    readonly property bool available: root.battery !== null
        && root.battery.available
        && root.dbusPath.length > 0
        && root.upowerReadable
        && root.supported
        && root.thresholdsVerified
    readonly property bool toggleEnabled: root.available && !root.pending && !root.settling

    readonly property string description: {
        if (!root.battery || !root.battery.available) return "Батарея не найдена"
        if (root.dbusPath.length === 0) return "Устройство батареи недоступно"
        if (!root.upowerReadable) return "Служба UPower недоступна"
        if (!root.supported) return "Не поддерживается этой батареей"
        if (!root.thresholdsVerified) {
            if (root.sysfsChecked && !root.sysfsAvailable)
                return "Не удалось проверить пороги заряда"
            if (root.startThreshold > 0 && root.endThreshold > 0)
                return "Пороги заряда " + root.startThreshold + "% / "
                    + root.endThreshold + "% не подтверждены"
            return "Пороги заряда 70% / 80% не подтверждены"
        }
        return "До " + root.endThreshold + "% · возобновление с " + root.startThreshold + "%"
    }

    function clearUpowerData(): void {
        root.verifyAttempts = 0
        root.settling = false
        root.settleCheckPending = false
        verifyRetryTimer.stop()
        chargeSettleTimer.stop()
        root.upowerReadable = false
        root.supported = false
        root.enabled = false
        root.startThreshold = 0
        root.endThreshold = 0
        root.settingsSupported = 0
        root.sysfsChecked = false
        root.sysfsAvailable = false
        root.sysfsStart = 0
        root.sysfsEnd = 0
    }

    function applyUpowerData(text: string): bool {
        try {
            const parsed = JSON.parse(String(text || ""))
            const properties = parsed && parsed.type === "a{sv}" && Array.isArray(parsed.data)
                ? parsed.data[0] : null
            if (!properties) return false
            const read = name => properties[name] ? properties[name].data : undefined
            const wasReadable = root.upowerReadable
            root.upowerReadable = true
            root.supported = read("ChargeThresholdSupported") === true
            const nextEnabled = read("ChargeThresholdEnabled") === true
            if (wasReadable && nextEnabled !== root.enabled) {
                root.settling = true
                root.settleCheckPending = false
                chargeSettleTimer.restart()
            }
            root.enabled = nextEnabled
            const start = Number(read("ChargeStartThreshold"))
            const end = Number(read("ChargeEndThreshold"))
            root.startThreshold = Number.isFinite(start) ? start : 0
            root.endThreshold = Number.isFinite(end) ? end : 0
            root.settingsSupported = Number(read("ChargeThresholdSettingsSupported")) || 0
            return true
        } catch (parseError) {
            console.warn("Forma: failed to parse UPower charge limit:", parseError)
            return false
        }
    }

    function startSysfsRead(): void {
        if (!root.validNativePath) {
            root.sysfsChecked = true
            root.sysfsAvailable = false
            root.sysfsStart = 0
            root.sysfsEnd = 0
            root.finishRefresh()
            return
        }
        if (sysfsProcess.running) {
            root.refreshQueued = true
            return
        }
        sysfsProcess.reset()
        sysfsProcess.command = ["cat", root.sysfsStartPath, root.sysfsEndPath]
        sysfsProcess.running = true
    }

    function finishRefresh(): void {
        if (root.refreshQueued) {
            root.refreshQueued = false
            Qt.callLater(root.refresh)
            return
        }
        if (root.settleCheckPending) {
            root.settleCheckPending = false
            root.settling = false
        }
        if (root.upowerReadable && root.supported && root.enabled
            && !root.thresholdsVerified && !root.pending) {
            if (root.verifyAttempts < 20) {
                root.verifyAttempts += 1
                verifyRetryTimer.restart()
            }
        } else if (root.thresholdsVerified) {
            root.verifyAttempts = 0
        }
    }

    function refresh(): void {
        if (root.shuttingDown) return
        if (!root.battery || !root.battery.available || !root.validNativePath) {
            root.clearUpowerData()
            root.error = ""
            return
        }
        if (readProcess.running || sysfsProcess.running) {
            root.refreshQueued = true
            return
        }
        readProcess.reset()
        readProcess.command = [
            "busctl", "--system", "--json=short", "call",
            "org.freedesktop.UPower", root.dbusPath,
            "org.freedesktop.DBus.Properties", "GetAll", "s",
            "org.freedesktop.UPower.Device"
        ]
        readProcess.running = true
    }

    function setEnabled(value: bool): void {
        if (!root.available || root.pending || root.settling) return
        if (value === root.enabled) {
            root.error = ""
            return
        }
        root.pending = true
        root.settling = false
        root.settleCheckPending = false
        root.verifyAttempts = 0
        verifyRetryTimer.stop()
        root.error = ""
        writeProcess.errorText = ""
        writeProcess.command = [
            "busctl", "--system", "call",
            "org.freedesktop.UPower", root.dbusPath,
            "org.freedesktop.UPower.Device", "EnableChargeThreshold",
            "b", value ? "true" : "false"
        ]
        writeProcess.running = true
    }

    Component.onCompleted: Qt.callLater(root.refresh)
    Component.onDestruction: root.shuttingDown = true

    onNativePathChanged: Qt.callLater(root.refresh)
    onBatteryChanged: Qt.callLater(root.refresh)

    Connections {
        target: root.battery

        function onAvailableChanged(): void {
            Qt.callLater(root.refresh)
        }
    }

    Timer {
        id: chargeSignalDelay
        interval: 180
        repeat: false
        onTriggered: root.refresh()
    }

    Timer {
        id: chargeSettleTimer
        interval: 2000
        repeat: false
        onTriggered: {
            root.settleCheckPending = true
            root.refresh()
        }
    }

    Timer {
        id: verifyRetryTimer
        interval: 500
        repeat: false
        onTriggered: root.refresh()
    }

    Timer {
        id: monitorRetry
        interval: 2000
        repeat: false
        onTriggered: {
            if (!root.shuttingDown) dbusMonitor.running = true
        }
    }

    Process {
        id: readProcess

        property string collectedText: ""
        property bool streamDone: false
        property bool exited: false
        property int exitCode: -1
        property bool handled: false

        function reset(): void {
            collectedText = ""
            streamDone = false
            exited = false
            exitCode = -1
            handled = false
        }

        function completeIfReady(): void {
            if (!exited || !streamDone || handled) return
            handled = true
            if (exitCode === 0 && root.applyUpowerData(collectedText)) {
                root.startSysfsRead()
            } else {
                root.clearUpowerData()
                root.finishRefresh()
            }
        }

        stdout: StdioCollector {
            onStreamFinished: {
                readProcess.collectedText = String(text || "")
                readProcess.streamDone = true
                readProcess.completeIfReady()
            }
        }

        onExited: (code, exitStatus) => {
            readProcess.exitCode = code
            readProcess.exited = true
            readProcess.completeIfReady()
        }
    }

    Process {
        id: sysfsProcess

        property string collectedText: ""
        property bool streamDone: false
        property bool exited: false
        property int exitCode: -1
        property bool handled: false

        function reset(): void {
            collectedText = ""
            streamDone = false
            exited = false
            exitCode = -1
            handled = false
        }

        function completeIfReady(): void {
            if (!exited || !streamDone || handled) return
            handled = true
            root.sysfsChecked = true
            if (exitCode === 0) {
                const lines = collectedText.split(/\r?\n/)
                    .map(line => line.trim())
                    .filter(line => line.length > 0)
                const start = Number(lines[0])
                const end = Number(lines[1])
                if (lines.length >= 2 && Number.isInteger(start) && Number.isInteger(end)
                    && start >= 0 && end <= 100 && start < end) {
                    root.sysfsAvailable = true
                    root.sysfsStart = start
                    root.sysfsEnd = end
                } else {
                    root.sysfsAvailable = false
                    root.sysfsStart = 0
                    root.sysfsEnd = 0
                }
            } else {
                root.sysfsAvailable = false
                root.sysfsStart = 0
                root.sysfsEnd = 0
            }
            root.finishRefresh()
        }

        stdout: StdioCollector {
            onStreamFinished: {
                sysfsProcess.collectedText = String(text || "")
                sysfsProcess.streamDone = true
                sysfsProcess.completeIfReady()
            }
        }

        onExited: (code, exitStatus) => {
            sysfsProcess.exitCode = code
            sysfsProcess.exited = true
            sysfsProcess.completeIfReady()
        }
    }

    Process {
        id: writeProcess

        property string errorText: ""

        stderr: StdioCollector {
            onStreamFinished: writeProcess.errorText = String(text || "").trim()
        }

        onExited: (exitCode, exitStatus) => {
            root.pending = false
            if (exitCode !== 0) {
                root.settling = false
                root.error = "Не удалось изменить ограничение заряда"
                if (writeProcess.errorText.length > 0)
                    console.warn("Forma: charge threshold:", writeProcess.errorText)
            } else {
                root.settling = true
                root.settleCheckPending = false
                root.verifyAttempts = 0
                root.error = ""
            }
            root.refresh()
            if (root.settling) chargeSettleTimer.restart()
        }
    }

    Process {
        id: dbusMonitor
        running: true
        command: [
            "dbus-monitor", "--system",
            "type='signal',interface='org.freedesktop.DBus.Properties',member='PropertiesChanged'"
        ]
        stderr: StdioCollector {}
        stdout: SplitParser {
            onRead: line => {
                const match = line.match(/path=([^; ]+)/)
                if (match) root.monitorPath = match[1]
                if (root.monitorPath === root.dbusPath
                    && (line.includes("ChargeThreshold") || line.includes("ChargeStartThreshold")
                        || line.includes("ChargeEndThreshold"))) {
                    chargeSignalDelay.restart()
                }
            }
        }
        onExited: {
            if (!root.shuttingDown) monitorRetry.restart()
        }
    }
}
