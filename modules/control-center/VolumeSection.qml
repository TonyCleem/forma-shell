import QtQuick
import QtQuick.Layouts
import "../../themes"
import "../../components"

ColumnLayout {
    id: root

    required property var audio
    property string screenName: ""

    spacing: Theme.spacing.sm

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm

        Icon {
            Layout.alignment: Qt.AlignVCenter
            name: root.audio && root.audio.available ? root.audio.barIcon : "volume-x"
            color: root.audio && root.audio.available ? Theme.colors.ink : Theme.colors.inkFaint
            size: Theme.metrics.controlIconSize
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1

            Text {
                Layout.fillWidth: true
                text: root.audio && root.audio.available
                    ? (root.audio.sinkName || "Устройство вывода") : "Аудиовыход недоступен"
                color: root.audio && root.audio.available ? Theme.colors.ink : Theme.colors.inkMuted
                font.family: Theme.typography.sans
                font.pixelSize: Theme.typography.labelSize
                font.weight: Theme.typography.weightMedium
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                text: !root.audio || !root.audio.available ? "PipeWire / WirePlumber не найден"
                    : root.audio.muted ? "Звук выключен" : "Громкость"
                color: Theme.colors.inkMuted
                font.family: Theme.typography.sans
                font.pixelSize: Theme.typography.captionSize
                elide: Text.ElideRight
            }
        }

        Text {
            Layout.alignment: Qt.AlignVCenter
            text: root.audio && root.audio.available ? root.audio.percent + "%" : "—"
            color: root.audio && root.audio.available ? Theme.colors.ink : Theme.colors.inkMuted
            font.family: Theme.typography.mono
            font.pixelSize: Theme.typography.timeSize
            font.weight: Theme.typography.weightMedium
        }

        IconButton {
            Layout.alignment: Qt.AlignVCenter
            icon: root.audio && root.audio.muted ? "volume-x" : "volume-2"
            label: root.audio && root.audio.muted ? "Включить звук" : "Выключить звук"
            active: root.audio ? root.audio.muted : false
            enabled: root.audio ? root.audio.available : false
            iconSize: Theme.metrics.controlIconSize
            onClicked: { if (root.audio) root.audio.toggleMuted() }
        }
    }

    SegmentedSlider {
        Layout.fillWidth: true
        from: 0
        to: 100
        stepSize: 1
        screenName: root.screenName
        segments: Theme.metrics.segmentedVolumeSegments
        enabled: root.audio ? root.audio.available : false
        value: root.audio && root.audio.available ? root.audio.percent : 0
        Accessible.name: "Громкость"
        onMoved: value => {
            if (root.audio) root.audio.setPercent(Math.round(value))
        }
    }
}
