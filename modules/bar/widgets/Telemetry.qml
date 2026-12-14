import QtQuick
import qs.theme
import qs.services
import qs.components
import qs.modules.bar.components

// Three fixed arc gauges. Values are clamped to fixed geometry and detailed
// readings appear only on hover.
SurfacePill {
    id: root

    property var barWindow: null
    property int hovered: -1

    horizontalPadding: Metrics.gaugePadding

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

    Row {
        height: Metrics.islandHeight
        spacing: Metrics.gaugeGap

        Item {
            id: cpuCell
            width: Metrics.gaugeSize
            height: Metrics.islandHeight

            RingGauge {
                anchors.centerIn: parent
                value: TelemetryService.cpuUsage
                accent: Theme.primary
                iconColor: Theme.primary
                icon: "cpu"
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onEntered: root.hovered = 0
                onExited: if (root.hovered === 0) root.hovered = -1
            }
        }

        Item {
            id: ramCell
            width: Metrics.gaugeSize
            height: Metrics.islandHeight

            RingGauge {
                anchors.centerIn: parent
                value: TelemetryService.ramUsage
                accent: Theme.foreground
                iconColor: Theme.foreground
                icon: "ram"
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onEntered: root.hovered = 1
                onExited: if (root.hovered === 1) root.hovered = -1
            }
        }

        Item {
            id: tempCell
            width: Metrics.gaugeSize
            height: Metrics.islandHeight

            RingGauge {
                anchors.centerIn: parent
                value: root.temperatureFraction
                accent: Theme.secondary
                iconColor: Theme.secondary
                icon: "thermometer"
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onEntered: root.hovered = 2
                onExited: if (root.hovered === 2) root.hovered = -1
            }
        }
    }

    Tooltip {
        parentWindow: root.barWindow
        anchorItem: root
        shown: root.hovered >= 0
        text: root.hoverText
    }
}
