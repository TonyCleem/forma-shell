pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "../../themes"

ColumnLayout {
    id: root

    required property var audio
    property string screenName: ""

    spacing: 0

    readonly property var devices: root.audio ? root.audio.inputs : []

    Item {
        Layout.fillWidth: true
        visible: root.devices.length === 0
        implicitHeight: emptyText.implicitHeight + Theme.metrics.soundPadding * 2

        Text {
            id: emptyText
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: Theme.metrics.soundPadding
            anchors.rightMargin: Theme.metrics.soundPadding
            anchors.topMargin: Theme.metrics.soundPadding
            text: "Нет доступных источников записи"
            color: Theme.colors.inkMuted
            font.family: Theme.typography.sans
            font.pixelSize: Theme.typography.labelSize
            wrapMode: Text.WordWrap
        }
    }

    Repeater {
        model: root.devices

        AudioDeviceItem {
            required property var modelData
            required property int index

            Layout.fillWidth: true
            audio: root.audio
            screenName: root.screenName
            node: modelData
            isOutput: false
            showDivider: index < root.devices.length - 1
        }
    }
}
