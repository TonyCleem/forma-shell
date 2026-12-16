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

    // Telemetry. A circular gauge at the capsule end is concentric with the
    // end cap: its 24 px box sits at (islandHeight - gaugeSize) / 2 = 4 px
    // from the capsule edge, so the gauge center (16 px) equals the capsule
    // end-cap center. The visible ring is 22 px (11 px outer radius) inside
    // the 24 px box; capsule R16 - ring R11 = 5 = border 1 + visible gap 4,
    // equal on all sides. The ring is a full circle with a 2 px stroke and
    // round caps, matching the compact dial form of the reference.
    readonly property int gaugeSize: 24
    readonly property real gaugeStroke: 2.0
    readonly property real gaugeCanvasInset: 1
    readonly property real gaugeVisibleRadius: gaugeSize / 2 - gaugeCanvasInset
    readonly property int gaugeInset: (islandHeight - gaugeSize) / 2
    readonly property int gaugeIconSize: 12
    readonly property int gaugeValueGap: 4
    readonly property int gaugeMetricGap: 4
    // Text sits 8 px from the outer capsule edge (matching TimeWeather);
    // the trailing spacer inside the content is textInset - inset = 4 px.
    readonly property int gaugeTextInset: 8
    // Fixed value slots: values never move the bar or the center group.
    readonly property int gaugeCpuValueWidth: 28
    readonly property int gaugeMemoryValueWidth: 42
    readonly property int gaugeTemperatureValueWidth: 22

    // Critical telemetry halo: same soft radial band as the workspace
    // activity glow, around the visible 22 px gauge ring. Outer radius 15
    // (30 px box) keeps the glow inside the 32 px capsule border.
    readonly property real telemetryCriticalGlowRadius: 15
    readonly property int telemetryCriticalGlowSize: telemetryCriticalGlowRadius * 2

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

    // Workspace activity glow. Outer circumference equals Pure Halo; the
    // luminous band thickness is the glow intensity at peak.
    readonly property int workspaceActivityGlowSize: ambientHaloSize
    readonly property real workspaceActivityGlowThickness:
        (workspaceActivityGlowSize - dotSize) / 2

    // Media capsule. Fixed width 168 (compact 132), height 32.
    // The cover is a 20 px circle (radius 10) inside a 26 px circular
    // progress ring (outer radius 13, stroke 2). The ring is concentric with
    // the cover (13 = 10 + 3) and with the capsule left end cap:
    // capsule R16 - ring R13 = 3 = border 1 + visible gap 2.
    // The ring box sits at frameInset 3; its center (16, 16) coincides with
    // the capsule end-cap center.
    readonly property int mediaWidth: 168
    readonly property int mediaCompactWidth: 132
    readonly property int mediaRingSize: 26
    readonly property int mediaRingStroke: 2
    readonly property int mediaCover: 20
    readonly property int mediaCoverRadius: 10
    readonly property int mediaCoverInset: (mediaRingSize - mediaCover) / 2
    readonly property int mediaRingRadius: mediaCoverRadius + mediaCoverInset
    readonly property int mediaFrameInset: (islandHeight - mediaRingSize) / 2
    readonly property int mediaCoverIcon: 11
    // 3 * 16 cells sit compactly (16 px center-to-center). Gaps are optical:
    // 2*3 + 26 + 8 + 78 + 2 + 48 = 168 (compact title 42 -> 132).
    // Truncated titles center inside their slot so their visible gaps to the
    // ring (~10 px) and first control glyph (~8 px) stay close to the ~8 px
    // visual gap between the control glyphs; short titles stay left-aligned.
    readonly property int mediaTitleGap: 8
    readonly property int mediaTitleWidth: 78
    readonly property int mediaTitleCompactWidth: 42
    readonly property int mediaTitleControlGap: 2
    readonly property int mediaControl: 16
    readonly property int mediaControlGap: 0
    readonly property int mediaControlBacking: 18
    readonly property int mediaControlRadius: mediaControlBacking / 2
    // 16 px icon in a 16 px cell scales the 24-grid by 2/3. Media glyphs use
    // a shared 13-unit cap height (8.7 px) and macOS-like rounded proportions;
    // Canvas antialiasing keeps the curves smooth at 1x and fractional DPR.
    readonly property int mediaControlIcon: 16
    // Hover/press feedback for the 18 px backing disc.
    readonly property real mediaControlHoverScale: 0.80
    readonly property real mediaControlPressedScale: 0.88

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
