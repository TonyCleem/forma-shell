pragma Singleton

import QtQuick
import Quickshell

// Compact geometry for a 14" laptop panel.
// The bar has no shared outer surface: every group is its own island.
Singleton {
    id: root

    readonly property int grid: 4

    // Floating island strip
    readonly property int screenMargin: 6
    readonly property int panelPadding: 4
    readonly property int panelBottomGap: 2

    // Common controls
    readonly property int islandHeight: 32
    readonly property int controlRadius: 16
    readonly property int borderWidth: 1
    readonly property int itemGap: 6
    readonly property int groupGap: 24
    readonly property int groupPadding: 8
    readonly property int centerSafeGap: 8

    // Icons and buttons
    readonly property int iconSize: 15
    readonly property int iconButtonSize: 26
    readonly property int iconButtonRadius: 8
    readonly property int circleButtonSize: 32

    // Time / weather
    readonly property int timeWidth: 42
    readonly property int dateWidth: 42
    readonly property int weatherIconSize: 14
    readonly property int temperatureWidth: 26

    // Telemetry
    readonly property int gaugeSize: 28
    readonly property real gaugeStroke: 2.2
    readonly property int gaugeGap: 5
    readonly property int gaugePadding: 6

    // Ambient workspaces + windows capsule.
    // Five geometry parameters are the single source of truth for the outer
    // rail. outerPadding is derived from workspaceSpacing so the edge inset and
    // every visible gap stay exactly equal.
    readonly property int workspaceSpacing: 10
    readonly property int dotSize: 8
    readonly property int capsuleHeight: 26
    readonly property int outerPadding: workspaceSpacing
    // Active window highlight: fills the window capsule so its visible edge
    // keeps the same 10 px gap to the next dot as the dots have between them.
    readonly property int ambientActiveBackingSize: capsuleHeight
    // Contour inset for an active window capsule that sits at an outer edge:
    // it keeps the same 3 px gap horizontally and vertically.
    readonly property real capsuleContourInset: (islandHeight - capsuleHeight) / 2

    readonly property int ambientHeight: islandHeight
    readonly property int ambientNestedPadding: 1
    readonly property int ambientWindowCell: 22
    readonly property int ambientWindowGap: 5
    readonly property int ambientWindowIcon: 18

    // Workspace drag capsule: app icons in one row, 5 px gap, up to five.
    // Width is derived from the existing cell/gap/inset tokens:
    // 2 * (ambientNestedPadding + borderWidth) + n * cell + (n - 1) * gap.
    readonly property int workspaceCapsuleMaxApps: 5
    readonly property int workspaceCapsuleEmptyDot: 6

    // Dashed workspace drop target.
    readonly property int workspaceDropRingSize: 16
    readonly property real workspaceDropStroke: 1.5
    readonly property real workspaceDropDash: 2

    // Pure Halo: a compact solid neutral disc around the active empty dot.
    readonly property int ambientHaloSize: 16

    // Media
    readonly property int mediaWidth: 168
    readonly property int mediaCompactWidth: 132
    readonly property int mediaCover: 26
    readonly property int mediaControl: 17

    // System indicators
    readonly property int systemCell: 16
    readonly property int systemGap: 7
    readonly property int batteryWidth: 38

    // Tooltips
    readonly property int tooltipHeight: 24
    readonly property int tooltipPadding: 7
    readonly property int tooltipRadius: 7

    // Adaptive thresholds (logical pixels)
    readonly property int compactBarWidth: 1180
    readonly property int narrowBarWidth: 1080
    readonly property int tinyBarWidth: 980
}
