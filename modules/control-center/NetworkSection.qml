pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "../../themes"
import "../../components"

ColumnLayout {
    id: root

    required property var service
    property bool active: false
    property real maxListHeight: 260
    property var pendingNetwork: null

    signal focusResetRequested

    spacing: Theme.spacing.sm

    function handleNetworkClick(network: var): void {
        if (!network) return
        if (service.isConnecting(network)) return
        if (network.connected) return
        if (service.needsPassword(network)) {
            pendingNetwork = network
        } else {
            service.connectNetwork(network, "")
        }
    }

    Binding {
        target: root.service ? root.service.wifiDevice : null
        property: "scannerEnabled"
        value: root.active
        when: root.service !== null && root.service.wifiDevice !== null
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm

        Icon {
            Layout.alignment: Qt.AlignVCenter
            name: root.service ? root.service.barIcon : "wifi-off"
            color: root.service && root.service.connected ? Theme.colors.ink : Theme.colors.inkMuted
            size: Theme.metrics.controlIconSize
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1

            Text {
                Layout.fillWidth: true
                text: root.service ? root.service.connectionName : "Сеть недоступна"
                color: Theme.colors.ink
                font.family: Theme.typography.sans
                font.pixelSize: Theme.typography.labelSize
                font.weight: Theme.typography.weightMedium
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                visible: text.length > 0
                text: root.service
                    ? (root.service.wiredConnected && root.service.wiredDevices.length > 0
                        ? (root.service.connectedWired?.name || "Проводное подключение")
                        : root.service.connectionDetail)
                    : ""
                color: Theme.colors.inkMuted
                font.family: Theme.typography.sans
                font.pixelSize: Theme.typography.captionSize
                elide: Text.ElideRight
            }
        }

        TextButton {
            Layout.alignment: Qt.AlignVCenter
            visible: root.service !== null && root.service.wiredConnected
            compact: true
            text: "Отключить"
            onClicked: { if (root.service) root.service.disconnectWired() }
        }

        ToggleSwitch {
            Layout.alignment: Qt.AlignVCenter
            visible: root.service !== null && root.service.wifiAvailable
            enabled: root.service !== null && root.service.wifiHardwareEnabled
            checked: root.service !== null && root.service.wifiEnabled
            label: "Wi-Fi"
            onToggled: value => { if (root.service) root.service.setWifiEnabled(value) }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: Theme.spacing.xs
        spacing: Theme.spacing.xs

        Text {
            Layout.fillWidth: true
            text: !root.service ? "Сеть недоступна"
                : !root.service.wifiAvailable ? "Wi-Fi адаптер не найден"
                : !root.service.wifiEnabled ? "Wi-Fi выключен"
                : root.service.networks.length === 0 ? "Сети не найдены" : "Доступные Wi-Fi сети"
            color: Theme.colors.inkFaint
            font.family: Theme.typography.sans
            font.pixelSize: Theme.typography.captionSize
            font.weight: Theme.typography.weightMedium
            elide: Text.ElideRight
        }

        Text {
            visible: root.service !== null && root.service.wifiAvailable
                && root.service.wifiEnabled && root.service.networks.length > 0
            text: root.service ? root.service.networks.length : 0
            color: Theme.colors.inkFaint
            font.family: Theme.typography.mono
            font.pixelSize: Theme.typography.captionSize
        }
    }

    Flickable {
        id: networkList
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(networkColumn.implicitHeight, root.maxListHeight)
        visible: root.service !== null && root.service.wifiAvailable
            && root.service.wifiEnabled && root.service.networks.length > 0
        contentWidth: width
        contentHeight: networkColumn.implicitHeight
        clip: true
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: networkColumn
            width: networkList.width
            spacing: Theme.spacing.xxs

            Repeater {
                model: root.service ? root.service.networks : []

                Column {
                    id: networkItem
                    required property var modelData
                    property string secret: ""

                    readonly property var network: modelData
                    readonly property bool isPending: root.pendingNetwork === network
                    readonly property bool needsSecret: root.service.needsPassword(network)
                    readonly property bool connecting: root.service.isConnecting(network)

                    width: networkColumn.width
                    spacing: Theme.spacing.xs

                    Rectangle {
                        id: row

                        readonly property bool hovered: pointer.containsMouse

                        width: parent.width
                        height: Theme.metrics.listRowHeight
                        radius: Theme.radii.item
                        color: hovered ? Theme.colors.hover
                            : networkItem.connecting ? Theme.colors.surfaceRaised
                            : "transparent"

                        MouseArea {
                            id: pointer
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            enabled: !networkItem.connecting
                            onClicked: root.handleNetworkClick(networkItem.network)
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Theme.spacing.md
                            anchors.rightMargin: Theme.spacing.sm
                            spacing: Theme.spacing.sm

                            Icon {
                                Layout.alignment: Qt.AlignVCenter
                                name: root.service.wifiIconFor(Math.round(Math.max(0, Math.min(1,
                                    networkItem.network.signalStrength)) * 100))
                                color: networkItem.network.connected ? Theme.colors.ink : Theme.colors.inkMuted
                                size: Theme.metrics.controlIconSize
                            }

                            Text {
                                Layout.fillWidth: true
                                text: networkItem.network.name || "Скрытая сеть"
                                color: Theme.colors.ink
                                font.family: Theme.typography.sans
                                font.pixelSize: Theme.typography.labelSize
                                font.weight: networkItem.network.connected
                                    ? Theme.typography.weightMedium : Theme.typography.weightRegular
                                elide: Text.ElideRight
                            }

                            Icon {
                                Layout.alignment: Qt.AlignVCenter
                                visible: root.service.isSecured(networkItem.network)
                                name: "lock"
                                color: Theme.colors.inkFaint
                                size: 12
                            }

                            Icon {
                                Layout.alignment: Qt.AlignVCenter
                                visible: networkItem.network.connected
                                name: "check"
                                color: Theme.colors.ink
                                size: Theme.metrics.smallIconSize
                            }

                            TextButton {
                                Layout.alignment: Qt.AlignVCenter
                                compact: true
                                primary: !networkItem.network.connected
                                enabled: !networkItem.connecting
                                text: networkItem.connecting ? "…"
                                    : networkItem.network.connected ? "Отключить"
                                    : networkItem.needsSecret ? "Пароль" : "Подключить"
                                onClicked: {
                                    if (networkItem.network.connected) {
                                        root.service.disconnectNetwork(networkItem.network)
                                    } else if (networkItem.needsSecret) {
                                        root.pendingNetwork = networkItem.isPending
                                            ? null : networkItem.network
                                    } else {
                                        root.handleNetworkClick(networkItem.network)
                                    }
                                }
                            }
                        }
                    }

                    RowLayout {
                        id: passwordRow
                        visible: networkItem.isPending && networkItem.needsSecret
                        width: parent.width
                        spacing: Theme.spacing.xs

                        FormTextField {
                            id: passwordField
                            Layout.fillWidth: true
                            password: true
                            placeholderText: "Пароль для " + (networkItem.network.name || "сети")
                            text: networkItem.secret
                            onTextEdited: value => networkItem.secret = value
                            onAccepted: {
                                if (networkItem.secret.length === 0) return
                                root.service.connectNetwork(networkItem.network, networkItem.secret)
                                root.pendingNetwork = null
                                networkItem.secret = ""
                            }
                            onCancelled: {
                                root.pendingNetwork = null
                                networkItem.secret = ""
                                root.focusResetRequested()
                            }
                        }

                        TextButton {
                            Layout.alignment: Qt.AlignVCenter
                            compact: true
                            primary: true
                            text: "Подключить"
                            enabled: networkItem.secret.length > 0
                            onClicked: {
                                root.service.connectNetwork(networkItem.network, networkItem.secret)
                                root.pendingNetwork = null
                                networkItem.secret = ""
                            }
                        }
                    }

                    onIsPendingChanged: { if (isPending) Qt.callLater(passwordField.forceInputFocus) }
                }
            }
        }
    }
}
