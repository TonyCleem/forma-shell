pragma Singleton

import QtQuick
import Quickshell

// Compact type scale. Open Sans remains the reference-compatible family.
Singleton {
    id: root

    readonly property string family: "Open Sans"
    readonly property string monoFamily: "JetBrainsMono Nerd Font"

    readonly property int displaySize: 16
    readonly property int titleSize: 12
    readonly property int bodySize: 11
    readonly property int labelSize: 10
    readonly property int captionSize: 9

    readonly property int regular: Font.Normal
    readonly property int medium: Font.Medium
    readonly property int semibold: Font.DemiBold

    readonly property real displaySpacing: 0.15
    readonly property real labelSpacing: 0.1
}
