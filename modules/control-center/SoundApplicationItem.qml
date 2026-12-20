pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "../../themes"
import "../../components"

ColumnLayout {
    id: root

    required property var audio
    required property var node
    property string screenName: ""
    property bool showDivider: true

    spacing: 0

    readonly property bool playback: root.audio ? root.audio.isPlaybackStream(root.node) : false
    readonly property bool muted: root.audio ? root.audio.nodeMuted(root.node) : false
    readonly property int percent: root.audio ? root.audio.nodePercent(root.node) : 0
    readonly property string title: root.audio ? root.audio.streamDisplayName(root.node) : ""
    readonly property string appId: root.audio ? root.audio.streamAppId(root.node) : ""
    readonly property string iconName: root.audio ? root.audio.streamIconName(root.node) : ""
    readonly property string muteIcon: root.playback
        ? (root.muted ? "volume-x" : "volume-2")
        : (root.muted ? "microphone-off" : "microphone")
    readonly property string muteLabel: root.playback
        ? (root.muted ? "Включить звук" : "Выключить звук")
        : (root.muted ? "Включить микрофон" : "Выключить микрофон")
    readonly property var targetNodes: root.audio
        ? (root.playback ? root.audio.outputs : root.audio.inputs) : []
    readonly property var targetModel: {
        const result = []
        for (let index = 0; index < root.targetNodes.length; ++index) {
            const target = root.targetNodes[index]
            if (!target) continue
            result.push({
                value: target.name,
                label: root.playback
                    ? root.audio.outputDisplayName(target)
                    : root.audio.inputDisplayName(target)
            })
        }
        return result
    }
    readonly property string currentTarget: root.audio
        ? root.audio.streamTargetName(root.node) : ""

    Item {
        Layout.fillWidth: true
        implicitHeight: content.implicitHeight + Theme.metrics.soundItemPadding * 2

        ColumnLayout {
            id: content
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: Theme.metrics.soundItemPadding
            anchors.leftMargin: Theme.metrics.soundPadding
            anchors.rightMargin: Theme.metrics.soundPadding
            spacing: Theme.metrics.soundRowGap

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                AppIcon {
                    Layout.alignment: Qt.AlignVCenter
                    appId: root.appId
                    themeIcon: root.iconName
                    fallbackIcon: root.playback ? "wave-sine" : "microphone"
                    size: Theme.metrics.soundDeviceIconSize
                }

                Text {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    text: root.title
                    color: Theme.colors.ink
                    font.family: Theme.typography.sans
                    font.pixelSize: Theme.typography.appSize
                    font.weight: Theme.typography.weightRegular
                    elide: Text.ElideRight
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                FlatIconButton {
                    Layout.alignment: Qt.AlignVCenter
                    icon: root.muteIcon
                    label: root.muteLabel
                    iconSize: Theme.metrics.controlIconSize
                    enabled: root.node && root.node.audio !== null
                    onClicked: {
                        if (root.audio) root.audio.toggleNodeMuted(root.node)
                    }
                }

                SegmentedSlider {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    from: 0
                    to: 100
                    stepSize: 1
                    screenName: root.screenName
                    segments: Theme.metrics.segmentedStreamSegments
                    enabled: root.node && root.node.audio !== null
                    value: root.percent
                    Accessible.name: root.title + " — громкость"
                    onMoved: value => {
                        if (root.audio) root.audio.setNodeVolume(root.node, value)
                    }
                }

                Text {
                    Layout.alignment: Qt.AlignVCenter
                    Layout.preferredWidth: Theme.metrics.soundSliderWidth
                    horizontalAlignment: Text.AlignRight
                    text: root.percent + "%"
                    color: root.muted ? Theme.colors.inkMuted : Theme.colors.ink
                    font.family: Theme.typography.mono
                    font.pixelSize: Theme.typography.labelSize
                    font.weight: Theme.typography.weightMedium
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                Text {
                    Layout.alignment: Qt.AlignVCenter
                    Layout.preferredWidth: Theme.metrics.soundStreamLabelWidth
                    text: root.playback ? "Вывод" : "Источник"
                    color: Theme.colors.inkMuted
                    font.family: Theme.typography.sans
                    font.pixelSize: Theme.typography.labelSize
                    font.weight: Theme.typography.weightRegular
                    elide: Text.ElideRight
                }

                RectangularSelect {
                    Layout.fillWidth: true
                    model: root.targetModel
                    currentValue: root.currentTarget
                    placeholder: root.playback ? "Нет вывода" : "Нет источника"
                    accessibleLabel: root.title + (root.playback ? " — вывод" : " — источник")
                    enabled: root.targetModel.length > 0 && root.node && root.node.audio !== null
                    onSelected: value => {
                        if (!root.audio) return
                        const target = root.targetNodes.find(node => String(node.name) === String(value))
                        if (target) root.audio.moveStream(root.node, target)
                    }
                }
            }
        }
    }

    Divider {
        Layout.fillWidth: true
        visible: root.showDivider
    }
}
