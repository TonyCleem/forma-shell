pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "../../themes"
import "../../components"

ColumnLayout {
    id: root

    required property var audio

    spacing: 0

    readonly property var cardList: root.audio ? root.audio.cards : []

    Item {
        Layout.fillWidth: true
        visible: root.cardList.length === 0
        implicitHeight: emptyText.implicitHeight + Theme.metrics.soundPadding * 2

        Text {
            id: emptyText
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: Theme.metrics.soundPadding
            anchors.rightMargin: Theme.metrics.soundPadding
            anchors.topMargin: Theme.metrics.soundPadding
            text: root.audio && root.audio.pulseError.length > 0
                ? root.audio.pulseError : "Нет доступных звуковых карт"
            color: Theme.colors.inkMuted
            font.family: Theme.typography.sans
            font.pixelSize: Theme.typography.labelSize
            wrapMode: Text.WordWrap
        }
    }

    Repeater {
        id: cardRepeater
        model: root.cardList

        ColumnLayout {
            id: cardItem
            required property var modelData
            required property int index

            readonly property var outputPorts: root.audio
                ? root.audio.cardPorts(cardItem.modelData, "output") : []
            readonly property var inputPorts: root.audio
                ? root.audio.cardPorts(cardItem.modelData, "input") : []
            readonly property string activeOutputPort: root.audio
                ? root.audio.cardActivePort(cardItem.modelData, "output") : ""
            readonly property string activeInputPort: root.audio
                ? root.audio.cardActivePort(cardItem.modelData, "input") : ""
            readonly property bool bluetooth: root.audio
                ? root.audio.cardIsBluetooth(cardItem.modelData) : false

            Layout.fillWidth: true
            spacing: 0

            Item {
                Layout.fillWidth: true
                implicitHeight: cardContent.implicitHeight + Theme.metrics.soundItemPadding * 2

                ColumnLayout {
                    id: cardContent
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

                        Icon {
                            Layout.alignment: Qt.AlignVCenter
                            name: cardItem.modelData.icon
                            size: Theme.metrics.soundDeviceIconSize
                            color: Theme.colors.inkMuted
                        }

                        Text {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            text: cardItem.modelData.label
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
                        visible: cardItem.modelData.profiles.length > 0

                        Text {
                            Layout.alignment: Qt.AlignVCenter
                            Layout.preferredWidth: Theme.metrics.soundConfigLabelWidth
                            text: cardItem.bluetooth ? "Режим Bluetooth" : "Профиль"
                            color: Theme.colors.inkMuted
                            font.family: Theme.typography.sans
                            font.pixelSize: Theme.typography.labelSize
                            font.weight: Theme.typography.weightRegular
                            elide: Text.ElideRight
                        }

                        RectangularSelect {
                            Layout.fillWidth: true
                            model: cardItem.modelData.profiles
                            currentValue: cardItem.modelData.activeProfile
                            placeholder: "Профиль"
                            accessibleLabel: cardItem.modelData.label + " — профиль"
                            onSelected: value => {
                                if (root.audio)
                                    root.audio.setCardProfile(cardItem.modelData.name, value)
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spacing.sm
                        visible: cardItem.outputPorts.length > 0

                        Text {
                            Layout.alignment: Qt.AlignVCenter
                            Layout.preferredWidth: Theme.metrics.soundConfigLabelWidth
                            text: "Порт выхода"
                            color: Theme.colors.inkMuted
                            font.family: Theme.typography.sans
                            font.pixelSize: Theme.typography.labelSize
                            font.weight: Theme.typography.weightRegular
                            elide: Text.ElideRight
                        }

                        RectangularSelect {
                            Layout.fillWidth: true
                            model: cardItem.outputPorts
                            currentValue: cardItem.activeOutputPort
                            placeholder: "Порт выхода"
                            accessibleLabel: cardItem.modelData.label + " — порт выхода"
                            onSelected: value => {
                                if (root.audio)
                                    root.audio.setCardPort(cardItem.modelData, "output", value)
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spacing.sm
                        visible: cardItem.inputPorts.length > 0

                        Text {
                            Layout.alignment: Qt.AlignVCenter
                            Layout.preferredWidth: Theme.metrics.soundConfigLabelWidth
                            text: "Порт входа"
                            color: Theme.colors.inkMuted
                            font.family: Theme.typography.sans
                            font.pixelSize: Theme.typography.labelSize
                            font.weight: Theme.typography.weightRegular
                            elide: Text.ElideRight
                        }

                        RectangularSelect {
                            Layout.fillWidth: true
                            model: cardItem.inputPorts
                            currentValue: cardItem.activeInputPort
                            placeholder: "Порт входа"
                            accessibleLabel: cardItem.modelData.label + " — порт входа"
                            onSelected: value => {
                                if (root.audio)
                                    root.audio.setCardPort(cardItem.modelData, "input", value)
                            }
                        }
                    }
                }
            }

            Divider {
                Layout.fillWidth: true
                visible: cardItem.index < root.cardList.length - 1
            }
        }
    }

    Item {
        Layout.fillWidth: true
        visible: root.cardList.length > 0
        Layout.preferredHeight: visible
            ? Theme.metrics.soundPadding - Theme.metrics.soundItemPadding : 0
    }
}
