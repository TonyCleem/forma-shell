pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "Tokens.js" as Tokens

QtObject {
    id: root

    readonly property FontLoader sansFont: FontLoader {
        source: "../assets/fonts/InterVariable.ttf"
    }

    readonly property FontLoader monoFont: FontLoader {
        source: "../assets/fonts/GeistMono.ttf"
    }

    readonly property FontLoader iconFont: FontLoader {
        source: "../assets/fonts/tabler-icons.ttf"
    }

    // Runtime switching points. A future theme manager only needs to change
    // these properties or write ~/.config/forma/theme.json.
    property string mode: Quickshell.env("FORMA_MODE") === "light" ? "light" : "dark"
    property string themeId: Quickshell.env("FORMA_THEME") || "opencode"
    property var customThemes: ({})
    property var customOverrides: ({})

    readonly property string configDirectory: Quickshell.env("XDG_CONFIG_HOME")
        || (Quickshell.env("HOME") + "/.config")

    readonly property var tokens: {
        const resolved = Tokens.resolve({ themes: root.customThemes }, root.themeId, root.mode)
        const finalTokens = Tokens.applyOverrides(resolved, root.customOverrides)
        if (root.sansFont.name) finalTokens.typography.sans = root.sansFont.name
        if (root.monoFont.name) finalTokens.typography.mono = root.monoFont.name
        if (root.iconFont.name) finalTokens.typography.icons = root.iconFont.name
        return finalTokens
    }

    readonly property var colors: tokens.colors
    readonly property var typography: tokens.typography
    readonly property var metrics: tokens.metrics
    readonly property var radii: tokens.radii
    readonly property var spacing: tokens.spacing
    readonly property var opacity: tokens.opacity
    readonly property var motion: tokens.motion
    readonly property var osd: tokens.osd
    readonly property var notifications: tokens.notifications

    function setMode(value: string): void {
        if (value === "dark" || value === "light") mode = value
    }

    function setTheme(value: string): void {
        if (value) themeId = value
    }

    function reloadConfig(): void {
        configFile.reload()
    }

    function loadConfig(): void {
        const source = configFile.text()
        if (!source || !source.trim()) {
            customThemes = ({})
            customOverrides = ({})
            return
        }
        try {
            const parsed = JSON.parse(source)
            if (parsed && typeof parsed === "object") {
                customThemes = parsed.themes && typeof parsed.themes === "object" ? parsed.themes : ({})
                customOverrides = parsed.overrides && typeof parsed.overrides === "object" ? parsed.overrides : ({})
                if (parsed.mode === "dark" || parsed.mode === "light") mode = parsed.mode
                if (typeof parsed.theme === "string" && parsed.theme.length > 0) themeId = parsed.theme
            }
        } catch (error) {
            console.warn("Forma: ignoring invalid theme.json:", error)
        }
    }

    property FileView configFile: FileView {
        path: root.configDirectory + "/forma/theme.json"
        watchChanges: true
        printErrors: false
        onLoaded: root.loadConfig()
        onFileChanged: reload()
        onLoadFailed: {
            root.customThemes = ({})
            root.customOverrides = ({})
            root.mode = Quickshell.env("FORMA_MODE") === "light" ? "light" : "dark"
            root.themeId = Quickshell.env("FORMA_THEME") || "opencode"
        }
    }
}
