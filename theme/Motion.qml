pragma Singleton

import QtQuick
import Quickshell
import qs.config

// Motion tokens. Every animation in the bar refers to one of these values.
Singleton {
    id: root

    readonly property int instant: 80
    readonly property int fast: 120
    readonly property int normal: 160
    readonly property int layout: 220
    readonly property int slow: 320

    // Workspace hover: enter is a little quicker than leave.
    readonly property int workspaceHoverIn: 140
    readonly property int workspaceHoverOut: 160
    readonly property int workspaceHoverEasing: Easing.OutCubic

    // Ambient workspaces + windows capsule.
    readonly property int ambientExpand: 280
    readonly property int ambientFocus: 260
    readonly property int ambientFade: 180
    readonly property int ambientEasing: Easing.OutCubic

    // Workspace activity glow: a short warm-up followed by a long afterglow.
    readonly property int workspaceActivityRise: 260
    readonly property int workspaceActivityFall: 900
    readonly property int workspaceActivityRiseEasing: Easing.InOutCubic
    readonly property int workspaceActivityFallEasing: Easing.OutCubic

    // Critical telemetry glow: slow cosine breath (rise+fall = 2.8 s) and a
    // soft presence fade on enter/leave; reduced motion keeps a steady halo.
    readonly property int telemetryCriticalCycle: 2800
    readonly property int telemetryCriticalFade: 600

    readonly property int easeOut: Easing.OutCubic
    readonly property int easeInOut: Easing.InOutCubic
    readonly property int easeStandard: Easing.OutQuart

    readonly property bool reduceMotion: Appearance.reduceMotion
}
