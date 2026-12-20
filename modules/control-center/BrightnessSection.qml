import QtQuick
import QtQuick.Layouts
import "../../themes"
import "../../components"

ColumnLayout {
    id: root

    required property var brightness
    required property string screenName

    readonly property bool available: brightness ? brightness.availableFor(screenName) : false
    readonly property int percent: brightness ? brightness.percentFor(screenName) : 0
    readonly property string deviceLabel: brightness ? brightness.deviceLabelFor(screenName) : ""
    readonly property string iconName: !available ? "sun-dim"
        : percent <= 33 ? "sun-dim" : percent <= 66 ? "sun-medium" : "sun"

    spacing: Theme.spacing.sm

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm

        Icon {
            Layout.alignment: Qt.AlignVCenter
            name: root.iconName
            color: root.available ? Theme.colors.ink : Theme.colors.inkFaint
            size: Theme.metrics.controlIconSize
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1

            Text {
                Layout.fillWidth: true
                text: root.screenName
                color: root.available ? Theme.colors.ink : Theme.colors.inkMuted
                font.family: Theme.typography.sans
                font.pixelSize: Theme.typography.labelSize
                font.weight: Theme.typography.weightMedium
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                text: root.available
                    ? (root.deviceLabel ? "Яркость · " + root.deviceLabel : "Яркость")
                    : "Управление яркостью недоступно для этого дисплея"
                color: Theme.colors.inkMuted
                font.family: Theme.typography.sans
                font.pixelSize: Theme.typography.captionSize
                elide: Text.ElideRight
            }
        }

        Text {
            Layout.alignment: Qt.AlignVCenter
            text: root.available ? root.percent + "%" : "—"
            color: root.available ? Theme.colors.ink : Theme.colors.inkMuted
            font.family: Theme.typography.mono
            font.pixelSize: Theme.typography.timeSize
            font.weight: Theme.typography.weightMedium
        }
    }

    SegmentedSlider {
        Layout.fillWidth: true
        from: 1
        to: 100
        stepSize: 1
        screenName: root.screenName
        segments: Theme.metrics.segmentedBrightnessSegments
        enabled: root.available
        value: root.available ? Math.max(1, root.percent) : 1
        Accessible.name: "Яркость"
        onMoved: value => {
            if (root.brightness) root.brightness.setPercent(root.screenName, Math.round(value))
        }
    }
}
