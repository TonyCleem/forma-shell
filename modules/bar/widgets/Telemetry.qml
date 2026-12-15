import QtQuick
import qs.theme
import qs.services
import qs.components
import qs.modules.bar.components

// Three compact circular gauges with values to the right of each gauge.
// The left gauge is concentric with the capsule end cap: its 24 px box is
// inset by (islandHeight - gaugeSize) / 2 = 4 px, so the gauge center
// coincides with the capsule radius center. Metric widgets sit 4 px apart;
// values occupy fixed-width slots, so only arc sweeps and digits change and
// the bar and center group never move.
SurfacePill {
    id: root

    property var barWindow: null
    property int hovered: -1

    horizontalPadding: Metrics.gaugeInset

    readonly property real temperatureFraction: {
        const value = TelemetryService.temperature;
        if (isNaN(value))
            return 0;
        return Math.max(0, Math.min(1, (value - 20) / 75));
    }

    readonly property string hoverText: {
        if (hovered === 0)
            return "CPU · " + TelemetryService.cpuDetail;
        if (hovered === 1)
            return "RAM · " + TelemetryService.ramDetail;
        if (hovered === 2)
            return "Temperature · " + TelemetryService.temperatureDetail;
        return "";
    }

    readonly property bool anyCritical: TelemetryService.cpuCritical
                                       || TelemetryService.ramCritical
                                       || TelemetryService.temperatureCritical
    // One shared breathing phase: all critical metrics pulse together, and
    // no animation ticks while the capsule is calm.
    property real criticalPhase: 0

    NumberAnimation {
        target: root
        property: "criticalPhase"
        from: 0
        to: 1
        duration: Motion.telemetryCriticalCycle
        loops: Animation.Infinite
        running: !Motion.reduceMotion && root.anyCritical
    }

    Row {
        height: Metrics.islandHeight
        spacing: Metrics.gaugeMetricGap

        TelemetryMetric {
            value: TelemetryService.cpuUsage
            accent: Theme.primary
            iconColor: Theme.primary
            icon: "cpu"
            valueText: TelemetryService.cpuValueText
            available: TelemetryService.cpuReady
            critical: TelemetryService.cpuCritical
            criticalPhase: root.criticalPhase
            valueWidth: Metrics.gaugeCpuValueWidth
            slotIndex: 0
            onHovered: root.hovered = slotIndex
            onUnhovered: if (root.hovered === slotIndex) root.hovered = -1
        }

        TelemetryMetric {
            value: TelemetryService.ramUsage
            accent: Theme.foreground
            iconColor: Theme.foreground
            icon: "ram"
            valueText: TelemetryService.memoryValueText
            available: TelemetryService.ramReady
            critical: TelemetryService.ramCritical
            criticalPhase: root.criticalPhase
            valueWidth: Metrics.gaugeMemoryValueWidth
            slotIndex: 1
            onHovered: root.hovered = slotIndex
            onUnhovered: if (root.hovered === slotIndex) root.hovered = -1
        }

        TelemetryMetric {
            value: root.temperatureFraction
            accent: Theme.secondary
            iconColor: Theme.secondary
            icon: "thermometer"
            valueText: TelemetryService.temperatureValueText
            available: TelemetryService.temperatureReady
            critical: TelemetryService.temperatureCritical
            criticalPhase: root.criticalPhase
            valueWidth: Metrics.gaugeTemperatureValueWidth
            trailingInset: Metrics.gaugeTextInset - Metrics.gaugeInset
            slotIndex: 2
            onHovered: root.hovered = slotIndex
            onUnhovered: if (root.hovered === slotIndex) root.hovered = -1
        }
    }

    Tooltip {
        parentWindow: root.barWindow
        anchorItem: root
        shown: root.hovered >= 0
        text: root.hoverText
    }
}
