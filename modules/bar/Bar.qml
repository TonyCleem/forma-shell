import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.theme
import qs.config
import qs.modules.bar.widgets
import qs.modules.bar.components

// One bar instance per screen.
// The bar has no shared surface: every group is an independent island.
// Left/right sections are anchored; the center group computes its own
// adaptive anchor from their actual geometry (see CenterGroup.qml).
PanelWindow {
    id: bar

    // Populated by Quickshell.Variants for each screen.
    property var modelData
    screen: modelData

    anchors {
        top: true
        left: true
        right: true
    }

    margins {
        top: Metrics.screenMargin
        left: Metrics.screenMargin
        right: Metrics.screenMargin
    }

    implicitHeight: Metrics.islandHeight + Metrics.panelBottomGap
    exclusiveZone: Metrics.screenMargin + implicitHeight
    color: "transparent"

    WlrLayershell.namespace: "forma-bar"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    readonly property int innerWidth: width - Metrics.panelPadding * 2
    readonly property bool compact: innerWidth < Metrics.compactBarWidth
    readonly property bool narrow: innerWidth < Metrics.narrowBarWidth
    readonly property bool tiny: innerWidth < Metrics.tinyBarWidth
    Item {
        id: content
        anchors.fill: parent

        Row {
            id: leftSection
            anchors.left: parent.left
            anchors.leftMargin: Metrics.panelPadding
            anchors.verticalCenter: parent.verticalCenter
            width: implicitWidth
            height: Metrics.islandHeight
            spacing: Metrics.itemGap

            TimeWeather {
                barWindow: bar
                compact: bar.compact
            }

            Telemetry {
                visible: !bar.compact
                barWindow: bar
            }
        }

        Row {
            id: rightSection
            anchors.right: parent.right
            anchors.rightMargin: Metrics.panelPadding
            anchors.verticalCenter: parent.verticalCenter
            width: implicitWidth
            height: Metrics.islandHeight
            spacing: Metrics.itemGap

            MediaPlayer {
                barWindow: bar
                compact: bar.tiny
            }

            SystemTray {
                barWindow: bar
                showBluetooth: !bar.tiny
                showBrightness: !bar.tiny
            }

            Notifications {
                barWindow: bar
            }

            ControlCenter {
                barWindow: bar
            }
        }

        CenterGroup {
            id: centerGroup
            anchors.verticalCenter: parent.verticalCenter
            leftSection: leftSection
            rightSection: rightSection
            screen: bar.screen
            barWindow: bar
        }
    }
}
