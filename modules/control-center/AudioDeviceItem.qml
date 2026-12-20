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
    property bool isOutput: true
    property bool showDivider: true

    spacing: 0

    readonly property bool isDefault: {
        if (!root.audio || !root.node) return false
        const current = root.isOutput ? root.audio.defaultSink : root.audio.defaultSource
        return current !== null && current !== undefined && current.id === root.node.id
    }
    readonly property bool muted: root.audio ? root.audio.nodeMuted(root.node) : false
    readonly property int percent: root.audio ? root.audio.nodePercent(root.node) : 0
    readonly property string title: root.audio
        ? (root.isOutput ? root.audio.outputDisplayName(root.node)
            : root.audio.inputDisplayName(root.node)) : ""
    readonly property string deviceIcon: root.audio
        ? (root.isOutput ? root.audio.outputIcon(root.node)
            : root.audio.inputIcon(root.node)) : "volume-2"
    readonly property string muteIcon: root.isOutput
        ? (root.muted ? "volume-x" : "volume-2")
        : (root.muted ? "microphone-off" : "microphone")
    readonly property string muteLabel: root.muted
        ? (root.isOutput ? "Включить звук" : "Включить микрофон")
        : (root.isOutput ? "Выключить звук" : "Выключить микрофон")

    TextMetrics {
        id: defaultIndicatorMetrics
        font.family: Theme.typography.mono
        font.pixelSize: Theme.typography.appSize
        font.weight: Theme.typography.weightMedium
        text: "[-]"
    }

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

            Item {
                id: titleArea
                Layout.fillWidth: true
                implicitHeight: titleRow.implicitHeight
                activeFocusOnTab: root.node && root.node.audio !== null
                Accessible.role: Accessible.Button
                Accessible.name: root.title
                Accessible.description: root.isDefault
                    ? (root.isOutput ? "Активное устройство вывода" : "Активный источник записи")
                    : (root.isOutput ? "Сделать устройством вывода по умолчанию"
                        : "Сделать источником записи по умолчанию")
                Accessible.onPressAction: titleArea.selectDevice()

                function selectDevice(): void {
                    if (!root.audio) return
                    if (root.isOutput) root.audio.selectOutput(root.node)
                    else root.audio.selectInput(root.node)
                }

                Rectangle {
                    visible: titleArea.activeFocus
                    anchors.fill: parent
                    anchors.margins: -3
                    color: "transparent"
                    border.width: 1
                    border.color: Theme.colors.focus
                    radius: 2
                }

                RowLayout {
                    id: titleRow
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    spacing: Theme.spacing.sm

                    Icon {
                        Layout.alignment: Qt.AlignVCenter
                        name: root.deviceIcon
                        size: Theme.metrics.soundDeviceIconSize
                        color: Theme.colors.inkMuted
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

                    Item {
                        Layout.alignment: Qt.AlignVCenter
                        Layout.preferredWidth: Math.ceil(defaultIndicatorMetrics.advanceWidth)
                        Layout.preferredHeight: defaultIndicator.implicitHeight

                        Text {
                            id: defaultIndicator
                            anchors.right: parent.right
                            anchors.rightMargin: -1.75
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width
                            horizontalAlignment: Text.AlignRight
                            text: root.isDefault ? "[-]" : "[ ]"
                            color: root.isDefault ? Theme.colors.ink : Theme.colors.inkMuted
                            font.family: Theme.typography.mono
                            font.pixelSize: Theme.typography.appSize
                            font.weight: Theme.typography.weightMedium
                            wrapMode: Text.NoWrap
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        titleArea.forceActiveFocus()
                        titleArea.selectDevice()
                    }
                }

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter
                        || event.key === Qt.Key_Space) {
                        titleArea.selectDevice()
                        event.accepted = true
                    }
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
                    segments: root.isOutput
                        ? Theme.metrics.segmentedVolumeSegments
                        : Theme.metrics.segmentedMicrophoneSegments
                    enabled: root.node && root.node.audio !== null
                    value: root.percent
                    Accessible.name: root.title + (root.isOutput ? " — громкость" : " — усиление")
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
        }
    }

    Divider {
        Layout.fillWidth: true
        visible: root.showDivider
    }
}
