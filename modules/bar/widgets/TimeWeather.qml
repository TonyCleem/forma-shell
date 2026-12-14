import QtQuick
import qs.theme
import qs.services
import qs.components

// Time is the primary element; date and weather are secondary.
// All three share one capsule, with fixed-width slots so minute or degree
// changes never move neighbouring widgets.
SurfacePill {
    id: root

    property var barWindow: null
    property bool compact: false

    horizontalPadding: 8

    Row {
        id: row
        height: Metrics.islandHeight
        spacing: 0

        Text {
            id: timeText
            width: Metrics.timeWidth
            height: Metrics.islandHeight
            text: ClockService.timeText
            color: Theme.foreground
            font.family: Typography.family
            font.pixelSize: Typography.displaySize
            font.weight: Typography.semibold
            font.letterSpacing: Typography.displaySpacing
            font.features: ({ "tnum": 1 })
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignLeft
            textFormat: Text.PlainText
        }

        Item {
            width: root.compact ? 6 : 4
            height: 1
        }

        Text {
            id: dateText
            visible: !root.compact
            width: visible ? Metrics.dateWidth : 0
            height: Metrics.islandHeight
            text: ClockService.dateText
            color: Theme.foregroundMuted
            font.family: Typography.family
            font.pixelSize: Typography.bodySize
            font.weight: Typography.medium
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignLeft
            textFormat: Text.PlainText
        }

        Item {
            width: root.compact ? 0 : 6
            height: 1
        }

        Item {
            id: weatherBlock
            width: Metrics.weatherIconSize + 3 + Metrics.temperatureWidth
            height: Metrics.islandHeight

            Row {
                anchors.fill: parent
                spacing: 3

                Item {
                    width: Metrics.weatherIconSize
                    height: Metrics.islandHeight

                    Icon {
                        anchors.centerIn: parent
                        name: WeatherService.conditionKey
                        size: Metrics.weatherIconSize
                        color: WeatherService.available
                               ? Theme.foreground
                               : Theme.foregroundMuted
                    }
                }

                Text {
                    width: Metrics.temperatureWidth
                    height: Metrics.islandHeight
                    text: WeatherService.temperatureText
                    color: WeatherService.available
                           ? Theme.foreground
                           : Theme.foregroundMuted
                    font.family: Typography.family
                    font.pixelSize: Typography.bodySize
                    font.weight: Typography.medium
                    font.features: ({ "tnum": 1 })
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignLeft
                    textFormat: Text.PlainText
                }
            }

            MouseArea {
                id: weatherHover
                anchors.fill: parent
                hoverEnabled: true
            }
        }
    }

    Tooltip {
        parentWindow: root.barWindow
        anchorItem: weatherBlock
        shown: weatherHover.containsMouse
        text: WeatherService.detail
    }
}
