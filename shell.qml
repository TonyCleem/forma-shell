//@ pragma IconTheme Adwaita

pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import "themes"
import "core"
import "services"
import "modules/background"
import "modules/bar"
import "modules/control-center"
import "modules/launcher"
import "modules/osd"
import "modules/notifications"

ShellRoot {
    id: root

    readonly property string wallpaperOverride: Quickshell.env("FORMA_WALLPAPER") || ""
    readonly property url wallpaperSource: {
        const value = root.wallpaperOverride
        if (value.startsWith("/")) return "file://" + value.split("/").map(encodeURIComponent).join("/")
        return Qt.resolvedUrl("assets/wallpaper/mount-starr-king.jpg")
    }
    readonly property string primaryScreenName: Quickshell.screens.length > 0 ? Quickshell.screens[0].name : ""

    function targetScreenName(): string {
        return umbriel.focusedOutputName.length > 0 ? umbriel.focusedOutputName : root.primaryScreenName
    }

    function popupAnchorXFor(name: string, screenName: string): real {
        if (name !== "calendar" && name !== "weather" && name !== "tray"
            && name !== "battery" && name !== "volume") return -1
        const bar = barVariants.instances.find(instance => instance.output && instance.output.name === screenName)
        if (bar) return bar.anchorXFor(name)
        const screen = Quickshell.screens.find(item => item.name === screenName)
        return screen ? screen.width / 2 : -1
    }

    function statusReport(): var {
        const brightnessByScreen = ({})
        for (const screen of Quickshell.screens) {
            brightnessByScreen[screen.name] = {
                available: brightness.availableFor(screen.name),
                percent: brightness.percentFor(screen.name),
                device: brightness.deviceLabelFor(screen.name)
            }
        }
        return {
            screens: Quickshell.screens.map(screen => ({
                name: screen.name,
                width: screen.width,
                height: screen.height,
                devicePixelRatio: screen.devicePixelRatio
            })),
            theme: { id: Theme.themeId, mode: Theme.mode },
            popup: state.popup,
            popupScreen: state.popupScreen,
            popupAnchorX: state.popupAnchorX,
            trayContextId: state.trayContextItem ? String(state.trayContextItem.id ?? "") : "",
            launcherOpen: state.launcherOpen,
            launcherScreen: state.launcherScreen,
            focusedOutput: umbriel.focusedOutputName,
            windows: umbriel.windows.length,
            workspaces: umbriel.workspaces.length,
            network: {
                available: network.available,
                wifiAvailable: network.wifiAvailable,
                wifiEnabled: network.wifiEnabled,
                connected: network.connected,
                name: network.connectionName,
                icon: network.barIcon,
                networks: network.networks.length
            },
            bluetooth: {
                available: bluetooth.available,
                enabled: bluetooth.enabled,
                connected: bluetooth.connectedDevices.length,
                devices: bluetooth.devices.length,
                icon: bluetooth.barIcon
            },
            audio: {
                available: audio.available,
                percent: audio.percent,
                muted: audio.muted,
                icon: audio.barIcon,
                sink: audio.sinkName,
                sinkId: audio.defaultSink ? audio.defaultSink.id : -1,
                sourceId: audio.defaultSource ? audio.defaultSource.id : -1,
                activeOutputKind: audio.activeOutputKind,
                activeOutputIcon: audio.activeOutputIcon,
                activeOutputLabel: audio.activeOutputLabel,
                activeOutputPort: audio.activeOutputPort,
                errorText: audio.errorText,
                pulseError: audio.pulseError,
                outputs: audio.outputs.map(node => ({
                    id: node.id,
                    name: String(node.name ?? ""),
                    label: audio.outputDisplayName(node),
                    icon: audio.outputIcon(node),
                    kind: audio.outputKind(node),
                    port: audio.sinkPortInfo(node) ? audio.sinkPortInfo(node).name : "",
                    percent: audio.nodePercent(node),
                    muted: audio.nodeMuted(node),
                    active: audio.defaultSink !== null && node.id === audio.defaultSink.id
                })),
                inputs: audio.inputs.map(node => ({
                    id: node.id,
                    name: String(node.name ?? ""),
                    label: audio.inputDisplayName(node),
                    icon: audio.inputIcon(node),
                    kind: audio.inputKind(node),
                    port: audio.sourcePortInfo(node) ? audio.sourcePortInfo(node).name : "",
                    percent: audio.nodePercent(node),
                    muted: audio.nodeMuted(node),
                    active: audio.defaultSource !== null && node.id === audio.defaultSource.id
                })),
                streams: audio.streams.map(node => ({
                    id: node.id,
                    name: String(node.name ?? ""),
                    serial: audio.streamSerial(node),
                    label: audio.streamDisplayName(node),
                    playback: audio.isPlaybackStream(node),
                    percent: audio.nodePercent(node),
                    muted: audio.nodeMuted(node),
                    target: audio.streamTargetName(node)
                })),
                cards: audio.cards.map(card => ({
                    name: card.name,
                    label: card.label,
                    activeProfile: card.activeProfile,
                    profiles: card.profiles,
                    outputPorts: audio.cardPorts(card, "output"),
                    inputPorts: audio.cardPorts(card, "input")
                }))
            },
            brightness: brightnessByScreen,
            weather: {
                available: weather.available,
                loading: weather.loading,
                temperature: weather.temperature,
                condition: weather.condition,
                icon: weather.icon,
                locationMode: weather.locationMode,
                locationQuery: weather.locationQuery,
                locationLabel: weather.locationLabel,
                resolvedLocation: weather.resolvedLocation,
                errorText: weather.errorText
            },
            keyboard: {
                names: umbriel.keyboardLayoutNames,
                index: umbriel.keyboardLayoutIndex
            },
            keyboardBacklight: {
                available: keyboardBacklight.available,
                level: keyboardBacklight.level,
                maxLevel: keyboardBacklight.maxLevel,
                levelCount: keyboardBacklight.levelCount,
                state: keyboardBacklight.state,
                label: keyboardBacklight.label,
                device: keyboardBacklight.deviceName,
                hardwareEvents: keyboardBacklight.hardwareEvents,
                watcherActive: keyboardBacklight.hardwareWatcherActive
            },
            osd: {
                layerVisible: osd.layerVisible,
                kind: osd.kind,
                opacity: osd.opacity,
                screen: osd.screenName,
                volumePercent: osd.volumePercent,
                volumeMuted: osd.volumeMuted,
                volumeIcon: osd.volumeIcon,
                brightnessPercent: osd.brightnessPercent,
                brightnessIcon: osd.brightnessIcon,
                brightnessScreen: osd.brightnessScreenName,
                backlightState: osd.backlightState,
                backlightLevel: osd.backlightLevel,
                backlightMaxLevel: osd.backlightMaxLevel,
                backlightLabel: osd.backlightLabel,
                layoutCode: osd.layoutCode,
                layoutName: osd.layoutName
            },
            notifications: notifications.statusReport(),
            screenshot: screenshot.statusReport(),
            battery: {
                available: battery.available,
                percent: battery.percent,
                level: battery.level,
                state: battery.state,
                icon: battery.barIcon,
                statusText: battery.statusText,
                onBattery: battery.onBattery,
                externalPower: battery.externalPower,
                nativePath: battery.nativePath,
                modelName: battery.modelName
            },
            powerProfiles: {
                available: powerProfiles.available,
                profile: powerProfiles.profile,
                profileName: powerProfiles.profileName(powerProfiles.profile),
                hasPerformanceProfile: powerProfiles.hasPerformanceProfile,
                degradationReason: powerProfiles.degradationReason,
                degradationText: powerProfiles.degradationText,
                profilePending: powerProfiles.profilePending,
                profileError: powerProfiles.profileError
            },
            chargeLimit: {
                available: chargeLimit.available,
                supported: chargeLimit.supported,
                enabled: chargeLimit.enabled,
                startThreshold: chargeLimit.startThreshold,
                endThreshold: chargeLimit.endThreshold,
                sysfsAvailable: chargeLimit.sysfsAvailable,
                sysfsStart: chargeLimit.sysfsStart,
                sysfsEnd: chargeLimit.sysfsEnd,
                thresholdsVerified: chargeLimit.thresholdsVerified,
                toggleEnabled: chargeLimit.toggleEnabled,
                pending: chargeLimit.pending,
                error: chargeLimit.error,
                description: chargeLimit.description
            },
            tray: {
                count: tray.count,
                items: tray.items.map(item => ({
                    id: item.id,
                    title: tray.itemLabel(item),
                    status: item.status,
                    hasMenu: item.hasMenu,
                    onlyMenu: item.onlyMenu
                }))
            },
            bars: barVariants.instances.map(bar => bar.layoutReport())
        }
    }

    Binding {
        target: ScreenMetrics
        property: "outputScales"
        value: {
            const scales = ({})
            const outputs = umbriel.outputs ?? []
            for (let index = 0; index < outputs.length; ++index) {
                const output = outputs[index]
                if (!output || !output.name) continue
                const scale = Number(output.scale)
                if (Number.isFinite(scale) && scale > 0)
                    scales[String(output.name)] = scale
            }
            return scales
        }
    }

    Binding {
        target: ScreenMetrics
        property: "scale"
        value: {
            const output = umbriel.focusedOutput
            const scale = output ? Number(output.scale) : NaN
            return Number.isFinite(scale) && scale > 0 ? scale : 1
        }
    }

    ShellState { id: state }
    Umbriel { id: umbriel }
    NetworkService { id: network }
    BluetoothService { id: bluetooth }
    AudioService { id: audio }
    BrightnessService { id: brightness }
    WeatherService { id: weather }
    GeocodingService { id: geocoding }
    TrayService { id: tray }
    BatteryService { id: battery }
    ChargeLimitService {
        id: chargeLimit
        battery: battery
    }
    PowerProfileService { id: powerProfiles }
    KeyboardBacklightService { id: keyboardBacklight }
    OsdService {
        id: osd
        audio: audio
        brightness: brightness
        umbriel: umbriel
        keyboardBacklight: keyboardBacklight
    }
    NotificationService {
        id: notifications
        umbriel: umbriel
    }
    ScreenshotService {
        id: screenshot
        notifications: notifications
    }

    Variants {
        model: Quickshell.screens

        Wallpaper {
            required property ShellScreen modelData
            output: modelData
            imageSource: root.wallpaperSource
        }
    }

    Variants {
        id: barVariants
        model: Quickshell.screens

        TopBar {
            required property ShellScreen modelData
            output: modelData
            state: state
            umbriel: umbriel
            network: network
            bluetooth: bluetooth
            audio: audio
            brightness: brightness
            battery: battery
            weather: weather
            tray: tray
        }
    }

    Variants {
        model: Quickshell.screens

        PopupLayer {
            required property ShellScreen modelData
            output: modelData
            state: state
            umbriel: umbriel
            network: network
            bluetooth: bluetooth
            audio: audio
            brightness: brightness
            battery: battery
            powerProfiles: powerProfiles
            chargeLimit: chargeLimit
            weather: weather
            geocoding: geocoding
            tray: tray
        }
    }

    Variants {
        model: Quickshell.screens

        Launcher {
            required property ShellScreen modelData
            output: modelData
            state: state
        }
    }

    Variants {
        model: Quickshell.screens

        OsdLayer {
            required property ShellScreen modelData
            output: modelData
            osd: osd
        }
    }

    Variants {
        model: Quickshell.screens

        NotificationPopup {
            required property ShellScreen modelData
            output: modelData
            service: notifications
            screenshotService: screenshot
        }
    }

    IpcHandler {
        target: "forma"

        function launcher(): void {
            state.toggleLauncher(root.targetScreenName())
        }

        function popup(name: string): void {
            const screenName = root.targetScreenName()
            state.togglePopup(name, screenName, root.popupAnchorXFor(name, screenName))
        }

        function controlCenter(): void {
            state.togglePopup("control", root.targetScreenName(), -1)
        }

        function close(): void {
            state.closePopup()
            state.closeLauncher()
        }

        function layoutNext(): void {
            umbriel.nextKeyboardLayout()
        }

        function trayMenu(id: string): void {
            const item = tray.items.find(entry => entry.id === id)
            if (!item) return
            const screenName = root.targetScreenName()
            const bar = barVariants.instances.find(instance => instance.output && instance.output.name === screenName)
            const screen = Quickshell.screens.find(entry => entry.name === screenName)
            const anchorX = bar ? bar.anchorXFor("tray") : (screen ? screen.width - 40 : 0)
            state.openTrayMenu(item, screenName, anchorX,
                Qt.point(anchorX, 42 + 8 + Theme.metrics.trayCellSize / 2))
        }

        function status(): string {
            return JSON.stringify(root.statusReport())
        }

        function themeMode(mode: string): void {
            Theme.setMode(mode)
        }

        function theme(name: string): void {
            Theme.setTheme(name)
        }

        function volumeUp(): void {
            audio.setPercent(audio.percent + 5)
        }

        function volumeDown(): void {
            audio.setPercent(Math.max(0, audio.percent - 5))
        }

        function volumeMute(): void {
            audio.toggleMuted()
        }

        function brightnessScreenName(): string {
            const target = root.targetScreenName()
            if (brightness.availableFor(target)) return target
            const fallback = Quickshell.screens.find(screen => brightness.availableFor(screen.name))
            return fallback ? fallback.name : target
        }

        function brightnessUp(): void {
            const screenName = brightnessScreenName()
            if (brightness.availableFor(screenName))
                brightness.setPercent(screenName, brightness.percentFor(screenName) + 5)
        }

        function brightnessDown(): void {
            const screenName = brightnessScreenName()
            if (brightness.availableFor(screenName))
                brightness.setPercent(screenName, brightness.percentFor(screenName) - 5)
        }

        function screenshotNotify(path: string): void {
            screenshot.notifyFile(path)
        }

        function screenshotRegion(): void {
            screenshot.captureRegion()
        }
    }
}
