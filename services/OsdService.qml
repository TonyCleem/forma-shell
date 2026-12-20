import QtQuick
import Quickshell
import "../themes"

Scope {
    id: root

    property var audio: null
    property var brightness: null
    property var umbriel: null
    property var keyboardBacklight: null

    property bool ready: false
    property bool layerVisible: false
    property real opacity: 0
    property bool fadingOut: false
    property string kind: ""
    property string screenName: ""

    property int volumePercent: 0
    property bool volumeMuted: false
    property string volumeIcon: "volume-x"
    property bool volumePrimed: false

    property int brightnessPercent: 0
    property string brightnessIcon: "sun"
    property string brightnessScreenName: ""
    property bool brightnessPrimed: false
    property var brightnessSnapshot: ({})

    property int backlightLevel: 0
    property int backlightMaxLevel: 0
    property string backlightState: "off"
    property string backlightLabel: "OFF"
    property bool backlightPrimed: false

    property string layoutCode: ""
    property string layoutName: ""
    property bool layoutPrimed: false
    property int lastLayoutIndex: -1
    property string lastLayoutName: ""

    function screenForOsd(): string {
        const focused = root.umbriel ? String(root.umbriel.focusedOutputName ?? "") : ""
        if (focused.length > 0) return focused
        const screens = Quickshell.screens ?? []
        return screens.length > 0 ? String(screens[0].name ?? "") : ""
    }

    function typeEnabled(kindName: string): bool {
        const settings = Theme.osd
        if (!settings || settings.enabled === false) return false
        const types = settings.types ?? ({})
        return types[kindName] !== false
    }

    function present(nextKind: string): void {
        if (!root.typeEnabled(nextKind)) return
        root.kind = nextKind
        root.screenName = root.screenForOsd()
        root.layerVisible = true
        displayTimer.restart()
        if (root.opacity >= 0.999) {
            fadeAnim.stop()
            root.fadingOut = false
            return
        }
        if (!root.fadingOut && fadeAnim.running) return
        root.fadingOut = false
        fadeAnim.stop()
        fadeAnim.duration = Theme.osd.showDuration
        fadeAnim.from = root.opacity
        fadeAnim.to = 1
        fadeAnim.start()
    }

    function beginHide(): void {
        if (!root.layerVisible) return
        root.fadingOut = true
        fadeAnim.stop()
        fadeAnim.duration = Theme.osd.hideDuration
        fadeAnim.from = root.opacity
        fadeAnim.to = 0
        fadeAnim.start()
    }

    // Volume

    function syncVolumeBaseline(): void {
        if (!root.audio) return
        root.volumePercent = root.audio.percent
        root.volumeMuted = root.audio.muted === true
        root.volumeIcon = root.audio.barIcon
    }

    function handleVolumeChanged(): void {
        if (!root.audio || !root.audio.available) return
        if (!root.volumePrimed) {
            root.volumePrimed = true
            root.syncVolumeBaseline()
            return
        }
        if (!root.ready) {
            root.syncVolumeBaseline()
            return
        }
        root.syncVolumeBaseline()
        root.present("volume")
    }

    // Screen brightness

    function brightnessMap(): var {
        const map = ({})
        if (!root.brightness) return map
        const screens = Quickshell.screens ?? []
        for (let index = 0; index < screens.length; ++index) {
            const name = String(screens[index].name ?? "")
            if (name.length === 0) continue
            if (root.brightness.availableFor(name))
                map[name] = root.brightness.percentFor(name)
        }
        return map
    }

    function brightnessIconFor(percent: int): string {
        return percent <= 33 ? "sun-dim" : percent <= 66 ? "sun-medium" : "sun"
    }

    function handleBrightnessChanged(): void {
        if (!root.brightness) return
        const current = root.brightnessMap()
        if (!root.brightnessPrimed) {
            root.brightnessPrimed = true
            root.brightnessSnapshot = current
            return
        }
        if (!root.ready) {
            root.brightnessSnapshot = current
            return
        }
        let changedScreen = ""
        for (const screenName in current) {
            if (!(screenName in root.brightnessSnapshot)
                || current[screenName] !== root.brightnessSnapshot[screenName]) {
                changedScreen = screenName
                break
            }
        }
        root.brightnessSnapshot = current
        if (changedScreen.length === 0) return
        root.brightnessPercent = current[changedScreen]
        root.brightnessScreenName = changedScreen
        root.brightnessIcon = root.brightnessIconFor(root.brightnessPercent)
        root.present("brightness")
    }

    // Keyboard backlight

    function syncBacklightBaseline(): void {
        if (!root.keyboardBacklight) return
        root.backlightLevel = root.keyboardBacklight.level
        root.backlightMaxLevel = root.keyboardBacklight.maxLevel
        root.backlightState = root.keyboardBacklight.state
        root.backlightLabel = root.keyboardBacklight.label
    }

    function handleBacklightChanged(): void {
        if (!root.keyboardBacklight || !root.keyboardBacklight.available) return
        if (!root.backlightPrimed) {
            root.backlightPrimed = true
            root.syncBacklightBaseline()
            return
        }
        if (!root.ready) {
            root.syncBacklightBaseline()
            return
        }
        root.syncBacklightBaseline()
        root.present("keyboardBacklight")
    }

    // Keyboard layout

    function currentLayoutName(): string {
        if (!root.umbriel) return ""
        const names = root.umbriel.keyboardLayoutNames ?? []
        const index = root.umbriel.keyboardLayoutIndex
        if (index < 0 || index >= names.length) return ""
        return String(names[index] ?? "")
    }

    function layoutCodeFor(name: string): string {
        const value = String(name || "").toLowerCase()
        const languages = {
            english: "EN", russian: "RU", ukrainian: "UK", belarusian: "BE",
            german: "DE", french: "FR", spanish: "ES", italian: "IT",
            portuguese: "PT", polish: "PL", czech: "CS", slovak: "SK",
            turkish: "TR", arabic: "AR", hebrew: "HE", japanese: "JA",
            chinese: "ZH", korean: "KO"
        }
        for (const language of Object.keys(languages)) {
            if (value.startsWith(language)) return languages[language]
        }
        const letters = String(name || "").replace(/[^A-Za-zА-Яа-я]/g, "")
        return (letters.slice(0, 2) || "—").toUpperCase()
    }

    function layoutDisplayNameFor(name: string): string {
        const value = String(name || "")
        const lower = value.toLowerCase()
        const languages = {
            english: "English", russian: "Русский", ukrainian: "Українська",
            belarusian: "Беларуская", german: "Deutsch", french: "Français",
            spanish: "Español", italian: "Italiano", portuguese: "Português",
            polish: "Polski", czech: "Čeština", slovak: "Slovenčina",
            turkish: "Türkçe", arabic: "العربية", hebrew: "עברית",
            japanese: "日本語", chinese: "中文", korean: "한국어"
        }
        for (const language of Object.keys(languages)) {
            if (lower.startsWith(language)) return languages[language]
        }
        return value
    }

    function syncLayoutBaseline(): void {
        if (!root.umbriel) return
        root.lastLayoutIndex = root.umbriel.keyboardLayoutIndex
        root.lastLayoutName = root.currentLayoutName()
    }

    function handleLayoutChanged(): void {
        const current = root.currentLayoutName()
        if (current.length === 0) return
        if (!root.layoutPrimed) {
            root.layoutPrimed = true
            root.syncLayoutBaseline()
            return
        }
        if (!root.ready) {
            root.syncLayoutBaseline()
            return
        }
        const index = root.umbriel.keyboardLayoutIndex
        if (index === root.lastLayoutIndex && current === root.lastLayoutName) return
        root.syncLayoutBaseline()
        root.layoutCode = root.layoutCodeFor(current)
        root.layoutName = root.layoutDisplayNameFor(current)
        root.present("keyboardLayout")
    }

    Component.onCompleted: {
        if (root.audio && root.audio.available) {
            root.volumePrimed = true
            root.syncVolumeBaseline()
        }
        root.brightnessSnapshot = root.brightnessMap()
        if (Object.keys(root.brightnessSnapshot).length > 0) root.brightnessPrimed = true
        if (root.keyboardBacklight && root.keyboardBacklight.available) {
            root.backlightPrimed = true
            root.syncBacklightBaseline()
        }
        if (root.currentLayoutName().length > 0) {
            root.layoutPrimed = true
            root.syncLayoutBaseline()
        }
    }

    Connections {
        target: root.audio

        function onAvailableChanged(): void {
            if (root.audio && root.audio.available) {
                root.volumePrimed = true
                root.syncVolumeBaseline()
            }
        }
        function onPercentChanged(): void { root.handleVolumeChanged() }
        function onMutedChanged(): void { root.handleVolumeChanged() }
        function onDefaultSinkChanged(): void { root.handleVolumeChanged() }
        function onBarIconChanged(): void {
            if (root.audio && root.audio.available)
                root.volumeIcon = root.audio.barIcon
        }
    }

    Connections {
        target: root.brightness
        function onDevicesChanged(): void { root.handleBrightnessChanged() }
    }

    Connections {
        target: root.keyboardBacklight
        function onValuesChanged(): void { root.handleBacklightChanged() }
    }

    Connections {
        target: root.umbriel

        function onKeyboardLayoutIndexChanged(): void { root.handleLayoutChanged() }
        function onKeyboardLayoutNamesChanged(): void { root.handleLayoutChanged() }
    }

    Timer {
        id: startupTimer
        interval: 600
        repeat: false
        running: true
        onTriggered: root.ready = true
    }

    Timer {
        id: displayTimer
        interval: Theme.osd.displayDuration
        repeat: false
        onTriggered: root.beginHide()
    }

    NumberAnimation {
        id: fadeAnim
        target: root
        property: "opacity"
        easing.type: Easing.OutCubic
        onFinished: {
            if (root.fadingOut && root.opacity <= 0.001) {
                root.layerVisible = false
                root.kind = ""
                root.fadingOut = false
            }
        }
    }
}
