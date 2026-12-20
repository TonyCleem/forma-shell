pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "../../themes"
import "../../components"

ColumnLayout {
    id: root

    required property var service
    property bool active: false
    property real maxListHeight: 240

    readonly property var otherDevices: service ? service.devices.filter(device => !device.connected) : []

    spacing: Theme.spacing.sm

    Binding {
        target: root.service ? root.service.adapter : null
        property: "discovering"
        value: root.active && root.service !== null && root.service.enabled
        when: root.service !== null && root.service.adapter !== null
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm

        Icon {
            Layout.alignment: Qt.AlignVCenter
            name: root.service ? root.service.barIcon : "bluetooth-off"
            color: root.service && root.service.enabled ? Theme.colors.ink : Theme.colors.inkMuted
            size: Theme.metrics.controlIconSize
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1

            Text {
                Layout.fillWidth: true
                text: root.service ? root.service.statusText : "Bluetooth недоступен"
                color: Theme.colors.ink
                font.family: Theme.typography.sans
                font.pixelSize: Theme.typography.labelSize
                font.weight: Theme.typography.weightMedium
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                visible: text.length > 0
                text: root.service && root.service.available && root.service.adapter
                    ? (root.service.adapter.name || root.service.adapter.adapterId || "") : ""
                color: Theme.colors.inkMuted
                font.family: Theme.typography.sans
                font.pixelSize: Theme.typography.captionSize
                elide: Text.ElideRight
            }
        }

        ToggleSwitch {
            Layout.alignment: Qt.AlignVCenter
            visible: root.service !== null && root.service.available
            checked: root.service !== null && root.service.enabled
            label: "Bluetooth"
            onToggled: value => { if (root.service) root.service.setEnabled(value) }
        }
    }

    Text {
        Layout.fillWidth: true
        visible: root.service === null || !root.service.available
            || !root.service.enabled || (root.service.devices.length === 0)
        text: !root.service || !root.service.available ? "Адаптер Bluetooth не найден"
            : !root.service.enabled ? "Включите Bluetooth, чтобы увидеть устройства"
            : "Устройства не найдены"
        color: Theme.colors.inkFaint
        font.family: Theme.typography.sans
        font.pixelSize: Theme.typography.captionSize
        wrapMode: Text.WordWrap
    }

    Flickable {
        id: deviceList
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(deviceColumn.implicitHeight, root.maxListHeight)
        visible: root.service !== null && root.service.available && root.service.enabled
            && root.service.devices.length > 0
        contentWidth: width
        contentHeight: deviceColumn.implicitHeight
        clip: true
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: deviceColumn
            width: deviceList.width
            spacing: Theme.spacing.xxs

            Text {
                visible: root.service !== null && root.service.connectedDevices.length > 0
                width: parent.width
                topPadding: Theme.spacing.xs
                bottomPadding: Theme.spacing.xs
                text: "Подключённые"
                color: Theme.colors.inkFaint
                font.family: Theme.typography.sans
                font.pixelSize: Theme.typography.captionSize
                font.weight: Theme.typography.weightMedium
            }

            Repeater {
                model: root.service ? root.service.connectedDevices : []

                DeviceRow {
                    required property var modelData
                    width: deviceColumn.width
                    device: modelData
                }
            }

            Text {
                visible: root.otherDevices.length > 0
                width: parent.width
                topPadding: Theme.spacing.sm
                bottomPadding: Theme.spacing.xs
                text: "Доступные устройства"
                color: Theme.colors.inkFaint
                font.family: Theme.typography.sans
                font.pixelSize: Theme.typography.captionSize
                font.weight: Theme.typography.weightMedium
            }

            Repeater {
                model: root.otherDevices

                DeviceRow {
                    required property var modelData
                    width: deviceColumn.width
                    device: modelData
                }
            }
        }
    }

    component DeviceRow: Rectangle {
        id: deviceRow
        required property var device
        readonly property bool hovered: devicePointer.containsMouse
        readonly property bool busy: device ? device.pairing === true : false

        height: Theme.metrics.listRowHeight
        radius: Theme.radii.item
        color: hovered ? Theme.colors.hover : "transparent"

        MouseArea {
            id: devicePointer
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            enabled: !deviceRow.busy
            onClicked: root.service.toggleDevice(deviceRow.device)
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.spacing.md
            anchors.rightMargin: Theme.spacing.sm
            spacing: Theme.spacing.sm

            Icon {
                Layout.alignment: Qt.AlignVCenter
                name: deviceRow.device && deviceRow.device.connected
                    ? "bluetooth-connected" : "bluetooth"
                color: deviceRow.device && deviceRow.device.connected
                    ? Theme.colors.ink : Theme.colors.inkMuted
                size: Theme.metrics.controlIconSize
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    Layout.fillWidth: true
                    text: root.service.deviceName(deviceRow.device)
                    color: Theme.colors.ink
                    font.family: Theme.typography.sans
                    font.pixelSize: Theme.typography.labelSize
                    font.weight: deviceRow.device && deviceRow.device.connected
                        ? Theme.typography.weightMedium : Theme.typography.weightRegular
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    text: root.service.deviceStatus(deviceRow.device)
                    color: Theme.colors.inkMuted
                    font.family: Theme.typography.sans
                    font.pixelSize: Theme.typography.captionSize
                    elide: Text.ElideRight
                }
            }

            TextButton {
                Layout.alignment: Qt.AlignVCenter
                compact: true
                primary: deviceRow.device !== null && !deviceRow.device.connected && !deviceRow.busy
                enabled: !deviceRow.busy
                text: root.service.actionLabel(deviceRow.device)
                onClicked: root.service.toggleDevice(deviceRow.device)
            }
        }
    }
}
