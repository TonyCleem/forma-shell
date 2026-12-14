pragma Singleton

import QtQuick
import Quickshell
import qs.config

// Single source of visual truth for all widgets.
// Widgets must never define their own palette. A future theme engine can
// replace `palette` (wallpaper-derived colors, user schemes) without changing
// any component code.
Singleton {
    id: root

    readonly property string mode: Appearance.mode

    readonly property bool isDark: {
        if (mode === "light")
            return false;
        if (mode === "dark")
            return true;
        // "auto": until a portal watcher exists, start from the dark reference.
        return true;
    }

    readonly property var palette: isDark ? Colors.dark : Colors.light

    // Semantic color tokens (required interface)
    readonly property color background: palette.background
    readonly property color surface: palette.surface
    readonly property color surfaceVariant: palette.surfaceVariant
    readonly property color surfaceHover: palette.surfaceHover
    readonly property color surfacePressed: palette.surfacePressed
    readonly property color foreground: palette.foreground
    readonly property color foregroundMuted: palette.foregroundMuted
    readonly property color primary: palette.primary
    readonly property color onPrimary: palette.onPrimary
    readonly property color secondary: palette.secondary
    readonly property color accent: palette.accent
    readonly property color outline: palette.outline
    readonly property color separator: palette.separator
    readonly property color success: palette.success
    readonly property color warning: palette.warning
    readonly property color error: palette.error
    readonly property color shadow: palette.shadow

    // Convenience semantic states derived from the palette, not independent.
    readonly property color iconDefault: foreground
    readonly property color iconMuted: foregroundMuted
    readonly property color textPrimary: foreground
    readonly property color textSecondary: foregroundMuted
    readonly property color track: separator
    readonly property color coverBorder: primary

    // Centralized opacity roles for overlays, borders and status detail.
    readonly property real opacityStrong: 0.85
    readonly property real opacityBorder: 0.65
    readonly property real opacityMuted: 0.62
    readonly property real opacityMedium: 0.55
    readonly property real opacityDisabled: 0.45
    readonly property real opacityBorderSoft: 0.30
    readonly property real opacityFaint: 0.25
    readonly property real opacitySubtle: 0.24
    readonly property real opacityTrack: 0.10
    readonly property real opacityHover: 0.90
    // Floating drag ghost: 70% keeps the surface recognizable while the
    // dashed drop target underneath remains visible.
    readonly property real opacityDragGhost: 0.70
    // Workspace source during a swap and the target's accent fill.
    readonly property real opacityWorkspaceSource: 0.35
    readonly property real opacityDropFill: 0.08

    // Workspace dots: inactive states are deliberately quieter than the
    // active Pure Halo, while remaining distinguishable by contrast.
    readonly property real opacityWorkspaceOccupied: 0.30
    readonly property real opacityWorkspaceEmpty: 0.10

    function withAlpha(color, alpha) {
        return Qt.rgba(color.r, color.g, color.b, alpha);
    }
}
