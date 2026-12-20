import QtQuick
import QtQuick.Layouts
import "../../themes"
import "../../components"

RowLayout {
    id: root

    property string screenName: ""
    property string activePopup: ""
    property var state: null
    property var umbriel: null
    property var network: null
    property var bluetooth: null
    property var audio: null
    property var brightness: null
    property var battery: null
    property var tray: null

    spacing: Theme.metrics.barGap

    function openOrToggle(name: string): void {
        if (root.state) root.state.togglePopup(name, root.screenName, -1)
    }

    function openControlCenter(): void {
        if (root.state) root.state.togglePopup("control", root.screenName, -1)
    }

    function anchorXFor(name: string): real {
        const item = name === "tray" ? trayButton
            : name === "battery" ? batteryButton
            : name === "volume" ? volumeButton : null
        if (!item) return -1
        const position = item.mapToItem(null, 0, 0)
        return position.x + item.width / 2
    }

    IconButton {
        id: trayButton
        barItem: true
        icon: root.activePopup === "tray" ? "chevron-up" : "chevron-down"
        label: "Системный трей" + (root.tray ? ": " + root.tray.count : "")
        active: root.activePopup === "tray"
        restColor: Theme.colors.ink
        onClicked: {
            if (root.state)
                root.state.togglePopup("tray", root.screenName, root.anchorXFor("tray"))
        }
    }

    KeyboardLayoutWidget {
        id: layoutWidget
        Layout.alignment: Qt.AlignVCenter
        visible: root.umbriel !== null && root.umbriel.keyboardLayoutNames.length > 0
        umbriel: root.umbriel
        onActivated: {
            if (root.umbriel) root.umbriel.nextKeyboardLayout()
        }
    }

    IconButton {
        barItem: true
        icon: root.network ? root.network.barIcon : "wifi-off"
        label: "Сеть: " + (root.network ? root.network.connectionName : "недоступна")
        active: root.activePopup === "network"
        restColor: Theme.colors.ink
        onClicked: root.openOrToggle("network")
        onSecondaryClicked: root.openControlCenter()
    }

    IconButton {
        barItem: true
        icon: root.bluetooth ? root.bluetooth.barIcon : "bluetooth-off"
        label: "Bluetooth: " + (root.bluetooth ? root.bluetooth.statusText : "недоступен")
        active: root.activePopup === "bluetooth"
        restColor: Theme.colors.ink
        onClicked: root.openOrToggle("bluetooth")
        onSecondaryClicked: root.openControlCenter()
    }

    AudioWidget {
        id: volumeButton
        Layout.alignment: Qt.AlignVCenter
        audio: root.audio
        activeState: root.activePopup === "volume"
        onClicked: root.openOrToggle("volume")
        onSecondaryClicked: root.openControlCenter()
    }

    BrightnessWidget {
        Layout.alignment: Qt.AlignVCenter
        brightness: root.brightness
        screenName: root.screenName
        activeState: root.activePopup === "brightness"
        onClicked: root.openOrToggle("brightness")
        onSecondaryClicked: root.openControlCenter()
    }

    BatteryWidget {
        id: batteryButton
        Layout.alignment: Qt.AlignVCenter
        battery: root.battery
        activeState: root.activePopup === "battery"
        onClicked: root.openOrToggle("battery")
        onSecondaryClicked: root.openControlCenter()
    }
}
