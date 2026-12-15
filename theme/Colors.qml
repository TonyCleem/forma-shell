pragma Singleton

import QtQuick
import Quickshell

// Canonical palette values. Only semantic names are exposed to widgets
// through Theme.qml. Colors use QML's #AARRGGBB notation where the first
// component is opacity.
Singleton {
    id: root

    readonly property var dark: ({
        background:     "#FF0E1213",
        surface:        "#CC192021",
        surfaceVariant: "#A61C2425",
        surfaceHover:   "#1FFFFFFF",
        surfacePressed: "#2EFFFFFF",
        foreground:     "#FFE9EFEC",
        foregroundMuted:"#FF94A19C",
        primary:        "#FFA9D6BE",
        onPrimary:      "#FF0E1A14",
        secondary:      "#FFE7C08D",
        accent:         "#FF9FC9D6",
        activity:       "#FFD9CE9A",
        outline:        "#1AFFFFFF",
        separator:      "#14FFFFFF",
        success:        "#FF8FCFA8",
        warning:        "#FFE7C08D",
        error:          "#FFE09A93",
        shadow:         "#66000000"
    })

    readonly property var light: ({
        background:     "#FFF1F4F0",
        surface:        "#EFFFFFFF",
        surfaceVariant: "#B8FFFFFF",
        surfaceHover:   "#14000000",
        surfacePressed: "#24000000",
        foreground:     "#FF18201D",
        foregroundMuted:"#FF5F6B65",
        primary:        "#FF3F7A5D",
        onPrimary:      "#FFFFFFFF",
        secondary:      "#FF96672C",
        accent:         "#FF2F6C7B",
        activity:       "#FF807752",
        outline:        "#1F000000",
        separator:      "#14000000",
        success:        "#FF2E7A4D",
        warning:        "#FF96672C",
        error:          "#FFB3473E",
        shadow:         "#33000000"
    })
}
