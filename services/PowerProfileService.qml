import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

Scope {
    id: root

    property bool serviceAvailable: false
    property int confirmedProfile: PowerProfile.Balanced
    readonly property int profile: confirmedProfile
    readonly property bool available: serviceAvailable
    property int pendingProfile: -1
    readonly property bool profilePending: pendingProfile !== -1
    property string profileError: ""
    property bool shuttingDown: false
    property int queuedReadTarget: -2
    property bool internalNativeSync: false

    readonly property bool hasPerformanceProfile: serviceAvailable
        && PowerProfiles.hasPerformanceProfile
    readonly property int degradationReason: PowerProfiles.degradationReason
    readonly property string degradationText: {
        if (degradationReason === PerformanceDegradationReason.LapDetected)
            return "Производительность ограничена: устройство находится на коленях"
        if (degradationReason === PerformanceDegradationReason.HighTemperature)
            return "Производительность ограничена: высокая температура"
        return ""
    }

    function profileKey(value: int): string {
        if (value === PowerProfile.PowerSaver) return "power-saver"
        if (value === PowerProfile.Performance) return "performance"
        return "balanced"
    }

    function profileName(value: int): string {
        if (value === PowerProfile.PowerSaver) return "Экономия"
        if (value === PowerProfile.Performance) return "Мощность"
        return "Баланс"
    }

    function profileIcon(value: int): string {
        if (value === PowerProfile.PowerSaver) return "leaf"
        if (value === PowerProfile.Performance) return "zap"
        return "gauge"
    }

    function profileFromOutput(output: string): int {
        const value = String(output || "").toLowerCase()
        if (value.includes("power-saver")) return PowerProfile.PowerSaver
        if (value.includes("performance")) return PowerProfile.Performance
        return PowerProfile.Balanced
    }

    function readActualProfile(target: int): void {
        if (root.shuttingDown) return
        if (actualProfileProcess.running) {
            root.queuedReadTarget = target
            return
        }
        actualProfileProcess.reset(target)
        actualProfileProcess.command = [
            "busctl", "--system", "get-property",
            "org.freedesktop.UPower.PowerProfiles",
            "/org/freedesktop/UPower/PowerProfiles",
            "org.freedesktop.UPower.PowerProfiles", "ActiveProfile"
        ]
        actualProfileProcess.running = true
    }

    function refreshProfile(): void {
        root.readActualProfile(-1)
    }

    function handleActualProfile(actual: int, target: int): void {
        if (target >= 0) {
            if (root.pendingProfile === target) {
                if (actual === target) {
                    root.confirmedProfile = target
                    root.pendingProfile = -1
                    root.profileError = ""
                    root.serviceAvailable = true
                    verifyTimer.stop()
                } else {
                    root.pendingProfile = -1
                    root.confirmedProfile = actual
                    root.profileError = "Не удалось переключить профиль питания"
                    root.serviceAvailable = true
                    if (PowerProfiles.profile !== actual) {
                        root.internalNativeSync = true
                        PowerProfiles.profile = actual
                        root.internalNativeSync = false
                    }
                }
            } else {
                root.confirmedProfile = actual
                root.serviceAvailable = true
            }
        } else {
            root.confirmedProfile = actual
            root.serviceAvailable = true
            if (root.pendingProfile === -1) root.profileError = ""
        }
    }

    function handleProfileReadFailure(target: int): void {
        if (target >= 0) {
            if (root.pendingProfile === target) {
                root.pendingProfile = -1
                root.profileError = "Не удалось проверить профиль питания"
                const actual = root.confirmedProfile
                if (PowerProfiles.profile !== actual) {
                    root.internalNativeSync = true
                    PowerProfiles.profile = actual
                    root.internalNativeSync = false
                }
            }
        } else if (root.pendingProfile === -1) {
            root.serviceAvailable = false
        }
    }

    function setProfile(value: int): void {
        if (root.shuttingDown || !root.serviceAvailable || root.profilePending) return
        if (value !== PowerProfile.PowerSaver
            && value !== PowerProfile.Balanced
            && value !== PowerProfile.Performance) return
        if (value === PowerProfile.Performance && !root.hasPerformanceProfile) {
            root.profileError = "Режим «Мощность» недоступен на этом устройстве"
            return
        }
        if (value === root.confirmedProfile) {
            root.profileError = ""
            return
        }
        root.pendingProfile = value
        root.profileError = ""
        root.internalNativeSync = false
        PowerProfiles.profile = value
        verifyTimer.restart()
    }

    Component.onCompleted: Qt.callLater(root.refreshProfile)
    Component.onDestruction: root.shuttingDown = true

    Connections {
        target: PowerProfiles

        function onProfileChanged(): void {
            if (root.shuttingDown || root.internalNativeSync || root.pendingProfile !== -1) return
            const nativeProfile = PowerProfiles.profile
            if (nativeProfile === root.confirmedProfile) return
            root.confirmedProfile = nativeProfile
            root.profileError = ""
            root.serviceAvailable = true
        }
    }

    Timer {
        id: verifyTimer
        interval: 350
        repeat: false
        onTriggered: {
            if (root.pendingProfile !== -1)
                root.readActualProfile(root.pendingProfile)
        }
    }

    Process {
        id: actualProfileProcess

        property int target: -1
        property string collectedText: ""
        property bool streamDone: false
        property bool exited: false
        property int exitCode: -1
        property bool handled: false

        function reset(nextTarget: int): void {
            target = nextTarget
            collectedText = ""
            streamDone = false
            exited = false
            exitCode = -1
            handled = false
        }

        function completeIfReady(): void {
            if (!exited || !streamDone || handled) return
            handled = true
            if (exitCode === 0)
                root.handleActualProfile(root.profileFromOutput(collectedText), target)
            else
                root.handleProfileReadFailure(target)

            if (root.queuedReadTarget !== -2) {
                const nextTarget = root.queuedReadTarget
                root.queuedReadTarget = -2
                root.readActualProfile(nextTarget)
            }
        }

        stdout: StdioCollector {
            onStreamFinished: {
                actualProfileProcess.collectedText = String(text || "")
                actualProfileProcess.streamDone = true
                actualProfileProcess.completeIfReady()
            }
        }

        onExited: (code, exitStatus) => {
            actualProfileProcess.exitCode = code
            actualProfileProcess.exited = true
            actualProfileProcess.completeIfReady()
        }
    }
}
