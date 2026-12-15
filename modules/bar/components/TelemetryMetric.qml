import QtQuick
import qs.theme

// One telemetry metric: fixed arc gauge followed by a fixed-width value slot.
// The gauge box sits at x = 0 in the metric; when the metric is the first
// child of the telemetry capsule, the capsule's gaugeInset aligns the gauge
// center with the capsule end-cap center (concentric rounding).
Item {
    id: root

    property real value: 0
    property color accent: Theme.primary
    property color iconColor: Theme.foreground
    property string icon: ""
    property string valueText: ""
    property bool available: true
    property bool critical: false
    property real criticalPhase: 0
    property int valueWidth: Metrics.gaugeCpuValueWidth
    property int trailingInset: 0
    property int slotIndex: -1
    signal hovered()
    signal unhovered()

    readonly property color effectiveAccent: critical ? Theme.error : accent
    readonly property color effectiveIconColor: critical ? Theme.error : iconColor
    readonly property color valueColor: critical
                                        ? Theme.error
                                        : (available ? Theme.foreground
                                                     : Theme.foregroundMuted)

    width: Metrics.gaugeSize + Metrics.gaugeValueGap + valueWidth
           + trailingInset
    height: Metrics.islandHeight

    TelemetryCriticalGlow {
        x: Metrics.gaugeSize / 2 - width / 2
        y: Metrics.islandHeight / 2 - height / 2
        active: root.critical && root.available
        phase: root.criticalPhase
        z: 0
    }

    RingGauge {
        x: 0
        anchors.verticalCenter: parent.verticalCenter
        width: Metrics.gaugeSize
        height: Metrics.gaugeSize
        value: root.value
        accent: root.effectiveAccent
        iconColor: root.effectiveIconColor
        icon: root.icon
        z: 1
    }

    Text {
        x: Metrics.gaugeSize + Metrics.gaugeValueGap
        width: root.valueWidth
        height: Metrics.islandHeight
        text: root.valueText
        color: root.valueColor
        z: 1
        font.family: Typography.family
        font.pixelSize: Typography.bodySize
        font.weight: Typography.medium
        font.features: ({ "tnum": 1 })
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: Text.AlignLeft
        textFormat: Text.PlainText
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onEntered: root.hovered()
        onExited: root.unhovered()
    }
}
