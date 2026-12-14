import QtQuick
import qs.theme
import qs.services
import qs.components

// System indicators share one capsule. They are informational: hover exposes
// the exact value, while charging/muted/offline/unavailable states are visible
// without changing the capsule's geometry.
SurfacePill {
    id: root

    property var barWindow: null
    property bool showBluetooth: true
    property bool showBrightness: true
    property int hovered: -1

    horizontalPadding: 7

    readonly property color networkTone: SystemService.networkAvailable
                                           && SystemService.networkConnected
                                           ? Theme.foreground : Theme.foregroundMuted
    readonly property color bluetoothTone: (SystemService.bluetoothAvailable
                                            && SystemService.bluetoothEnabled)
                                           ? Theme.foreground : Theme.foregroundMuted
    readonly property color batteryTone: {
        if (!SystemService.batteryAvailable)
            return Theme.foregroundMuted;
        if (SystemService.batteryCharging)
            return Theme.primary;
        if (SystemService.batteryPercent <= 10)
            return Theme.error;
        if (SystemService.batteryPercent <= 20)
            return Theme.warning;
        return Theme.success;
    }
    readonly property string hoverText: {
        if (hovered === 0)
            return SystemService.networkDetail;
        if (hovered === 1)
            return SystemService.bluetoothDetail;
        if (hovered === 2)
            return SystemService.volumeDetail;
        if (hovered === 3)
            return SystemService.brightnessDetail;
        if (hovered === 4)
            return SystemService.batteryDetail;
        return "";
    }

    component IndicatorCell: Item {
        id: cell

        property string glyph: ""
        property color tone: Theme.foreground
        property int slotIndex: -1

        width: Metrics.systemCell
        height: Metrics.islandHeight

        Icon {
            anchors.centerIn: parent
            name: cell.glyph
            size: Metrics.iconSize
            color: cell.tone
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onEntered: root.hovered = cell.slotIndex
            onExited: if (root.hovered === cell.slotIndex) root.hovered = -1
        }
    }

    Row {
        height: Metrics.islandHeight
        spacing: Metrics.systemGap

        IndicatorCell {
            glyph: "wifi"
            tone: root.networkTone
            slotIndex: 0
        }

        IndicatorCell {
            visible: root.showBluetooth
            glyph: "bluetooth"
            tone: root.bluetoothTone
            slotIndex: 1
        }

        IndicatorCell {
            glyph: SystemService.volumeMuted ? "volumeMuted" : "volume"
            tone: SystemService.audioAvailable
                  ? (SystemService.volumeMuted ? Theme.foregroundMuted : Theme.foreground)
                  : Theme.foregroundMuted
            slotIndex: 2
        }

        IndicatorCell {
            visible: root.showBrightness
            glyph: "brightness"
            tone: SystemService.brightnessAvailable
                  ? Theme.secondary : Theme.foregroundMuted
            slotIndex: 3
        }

        Item {
            id: batteryItem
            width: Metrics.batteryWidth
            height: Metrics.islandHeight

            Rectangle {
                id: batteryBody
                anchors.verticalCenter: parent.verticalCenter
                width: 34
                height: 20
                radius: 6
                color: "transparent"
                border.width: Metrics.borderWidth
                border.color: Theme.withAlpha(root.batteryTone,
                                             SystemService.batteryAvailable ? Theme.opacityMuted : Theme.opacityBorderSoft)
                antialiasing: true

                Row {
                    anchors.centerIn: parent
                    spacing: 2

                    Item {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: SystemService.batteryCharging
                        width: 8
                        height: 14

                        Icon {
                            anchors.centerIn: parent
                            name: "bolt"
                            size: 8
                            color: root.batteryTone
                        }
                    }

                    Text {
                        text: SystemService.batteryAvailable
                              ? String(SystemService.batteryPercent)
                              : "—"
                        color: root.batteryTone
                        font.family: Typography.family
                        font.pixelSize: Typography.labelSize
                        font.weight: Typography.semibold
                        font.features: ({ "tnum": 1 })
                        verticalAlignment: Text.AlignVCenter
                        textFormat: Text.PlainText
                    }
                }
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                x: batteryBody.x + batteryBody.width + 1
                width: 3
                height: 7
                radius: 1
                color: Theme.withAlpha(root.batteryTone,
                                       SystemService.batteryAvailable ? Theme.opacityMuted : Theme.opacityBorderSoft)
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onEntered: root.hovered = 4
                onExited: if (root.hovered === 4) root.hovered = -1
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
