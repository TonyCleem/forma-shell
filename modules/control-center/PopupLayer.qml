pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../../themes"
import "../../components"

PanelWindow {
    id: root

    required property ShellScreen output
    required property var state
    required property var network
    required property var bluetooth
    required property var audio
    required property var brightness
    required property var battery
    required property var powerProfiles
    required property var chargeLimit
    required property var weather
    required property var geocoding
    required property var umbriel
    required property var tray

    readonly property bool visibleHere: state.popup.length > 0 && state.popupScreen === output.name
    readonly property string popupKind: visibleHere ? state.popup : ""
    readonly property string title: ({
        network: "Сеть",
        bluetooth: "Bluetooth",
        volume: "Звук",
        brightness: "Яркость",
        battery: "Батарея",
        calendar: "Календарь",
        weather: "Погода",
        tray: "Системный трей",
        control: "Центр управления"
    })[popupKind] ?? ""
    readonly property int trayColumns: Math.min(Theme.metrics.trayMaxColumns,
        Math.max(1, root.tray ? root.tray.count : 1))
    readonly property real panelWidth: popupKind === "control" ? Theme.metrics.popupControlWidth
        : popupKind === "battery" ? Theme.metrics.batteryPopupWidth
        : popupKind === "volume" ? Theme.metrics.soundPopupWidth
        : popupKind === "tray"
            ? (root.tray && root.tray.count > 0
                ? root.trayColumns * Theme.metrics.trayCellSize
                    + (root.trayColumns - 1) * Theme.spacing.xs + Theme.spacing.xs * 2
                : 144)
            : (popupKind === "brightness" || popupKind === "calendar")
                ? Theme.metrics.popupNarrowWidth : Theme.metrics.popupWidth
    readonly property real panelPadding: popupKind === "tray" ? Theme.spacing.xs
        : (popupKind === "battery" || popupKind === "volume") ? 0 : Theme.spacing.lg
    readonly property real panelRadius: popupKind === "tray" ? Theme.radii.trayPanel
        : popupKind === "battery" ? Theme.radii.batteryPopup
        : popupKind === "volume" ? Theme.radii.soundPopup : Theme.radii.panel
    readonly property bool showHeader: popupKind !== "tray" && popupKind !== "battery"
        && popupKind !== "volume"
    readonly property real topOffset: Theme.metrics.barHeight + Theme.metrics.popupOffset
    readonly property bool followsWidget: popupKind === "calendar" || popupKind === "weather"
        || popupKind === "tray" || popupKind === "battery" || popupKind === "volume"
    readonly property real panelX: {
        const margin = Theme.metrics.popupOffset
        const rightAligned = root.width - root.panelWidth - margin
        if (!root.followsWidget || root.state.popupAnchorX < 0) return rightAligned
        const preferred = root.state.popupAnchorX - root.panelWidth / 2
        return Math.max(margin, Math.min(root.width - root.panelWidth - margin, preferred))
    }

    visible: visibleHere
    screen: output
    anchors {
        top: true
        left: true
        right: true
        bottom: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "forma-popup"
    WlrLayershell.keyboardFocus: visibleHere ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    onVisibleHereChanged: {
        if (visibleHere) Qt.callLater(keyboardFocusItem.forceActiveFocus)
    }

    Item {
        id: keyboardFocusItem
        anchors.fill: parent
        focus: root.visibleHere

        Keys.onEscapePressed: event => {
            if (root.state.trayContextItem !== null) root.state.closeTrayMenu()
            else root.state.closePopup()
            event.accepted = true
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.state.closePopup()
        }

        Rectangle {
            id: panel
            z: 1
            x: Math.round(root.panelX)
            y: root.topOffset
            width: root.panelWidth
            height: panelContent.implicitHeight + root.panelPadding * 2
            color: root.popupKind === "tray"
                ? Theme.colors.surface
                : Qt.alpha(Theme.colors.surface, Theme.opacity.panel)
            border.width: 1
            border.color: Theme.colors.border
            radius: root.panelRadius

            MouseArea {
                z: -1
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onPressed: mouse => mouse.accepted = true
            }

            ColumnLayout {
                id: panelContent
                x: root.panelPadding
                y: root.panelPadding
                width: panel.width - root.panelPadding * 2
                spacing: (root.popupKind === "battery" || root.popupKind === "volume")
                    ? 0 : Theme.spacing.md

                RowLayout {
                    visible: root.showHeader
                    Layout.fillWidth: true
                    spacing: Theme.spacing.sm

                    Text {
                        Layout.fillWidth: true
                        text: root.title
                        color: Theme.colors.ink
                        font.family: Theme.typography.sans
                        font.pixelSize: Theme.typography.titleSize
                        font.weight: Theme.typography.weightSemiBold
                        elide: Text.ElideRight
                    }

                    IconButton {
                        Layout.preferredWidth: 24
                        Layout.preferredHeight: 24
                        implicitWidth: 24
                        implicitHeight: 24
                        icon: "x"
                        iconSize: 14
                        label: "Закрыть"
                        onClicked: root.state.closePopup()
                    }
                }

                Divider {
                    Layout.fillWidth: true
                    visible: root.showHeader
                }

                Loader {
                    id: bodyLoader
                    Layout.fillWidth: true
                    Layout.preferredHeight: item ? item.implicitHeight : 0
                    sourceComponent: root.popupKind === "network" ? networkComponent
                        : root.popupKind === "bluetooth" ? bluetoothComponent
                        : root.popupKind === "volume" ? volumeComponent
                        : root.popupKind === "brightness" ? brightnessComponent
                        : root.popupKind === "battery" ? batteryComponent
                        : root.popupKind === "calendar" ? calendarComponent
                        : root.popupKind === "weather" ? weatherComponent
                        : root.popupKind === "tray" ? trayComponent
                        : root.popupKind === "control" ? controlComponent
                        : null
                    onLoaded: {
                        if (item) item.width = Qt.binding(function() { return panelContent.width })
                    }
                }
            }
        }

        MouseArea {
            visible: root.visibleHere && root.state.trayContextItem !== null
            z: 5
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: mouse => {
                mouse.accepted = true
                root.state.closeTrayMenu()
            }
        }

        TrayContextMenu {
            id: trayContextMenu
            z: 10
            visible: root.visibleHere && root.state.trayContextItem !== null
            trayItem: root.state.trayContextItem
            anchorPosition: root.state.trayContextPosition
            screenWidth: root.width
            screenHeight: root.height
            panelLeft: panel.x
            onCloseRequested: root.state.closeTrayMenu()
        }
    }

    Connections {
        target: root.state
        function onTrayContextItemChanged(): void {
            if (root.state.trayContextItem !== null) Qt.callLater(trayContextMenu.forceActiveFocus)
            else if (root.visibleHere) Qt.callLater(keyboardFocusItem.forceActiveFocus)
        }
    }

    Component {
        id: networkComponent
        NetworkSection {
            service: root.network
            active: root.visibleHere
            maxListHeight: 300
            onFocusResetRequested: Qt.callLater(keyboardFocusItem.forceActiveFocus)
        }
    }

    Component {
        id: bluetoothComponent
        BluetoothSection {
            service: root.bluetooth
            active: root.visibleHere
            maxListHeight: 280
        }
    }

    Component {
        id: volumeComponent
        SoundSection {
            audio: root.audio
            screenName: root.output.name
        }
    }

    Component {
        id: brightnessComponent
        BrightnessSection {
            brightness: root.brightness
            screenName: root.output.name
        }
    }

    Component {
        id: batteryComponent
        BatterySection {
            battery: root.battery
            powerProfiles: root.powerProfiles
            chargeLimit: root.chargeLimit
            screenName: root.output.name
        }
    }

    Component {
        id: calendarComponent
        CalendarSection {}
    }

    Component {
        id: weatherComponent
        WeatherSection {
            weather: root.weather
            geocoding: root.geocoding
            onFocusResetRequested: Qt.callLater(keyboardFocusItem.forceActiveFocus)
        }
    }

    Component {
        id: trayComponent
        TraySection {
            service: root.tray
            onCloseRequested: root.state.closePopup()
            onContextRequested: (item, position) => {
                root.state.trayContextItem = item
                root.state.trayContextPosition = position
            }
        }
    }

    Component {
        id: controlComponent
        ControlCenter {
            network: root.network
            bluetooth: root.bluetooth
            audio: root.audio
            brightness: root.brightness
            screenName: root.output.name
            active: root.visibleHere
        }
    }
}
