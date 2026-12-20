import QtQuick
import Quickshell
import Quickshell.Bluetooth

Scope {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null
    readonly property bool enabled: adapter?.enabled ?? false
    readonly property bool discovering: adapter?.discovering ?? false

    readonly property var devices: {
        if (!adapter) return []
        const list = Bluetooth.devices.values.filter(device => device.adapter === adapter)
        list.sort((first, second) => {
            if (first.connected !== second.connected) return first.connected ? -1 : 1
            if (first.paired !== second.paired) return first.paired ? -1 : 1
            const firstName = first.name || first.deviceName || first.address || ""
            const secondName = second.name || second.deviceName || second.address || ""
            return String(firstName).localeCompare(String(secondName))
        })
        return list
    }

    readonly property var connectedDevices: devices.filter(device => device.connected)
    readonly property bool anyConnected: connectedDevices.length > 0

    readonly property string barIcon: {
        if (!available || !enabled) return "bluetooth-off"
        return anyConnected ? "bluetooth-connected" : "bluetooth"
    }

    readonly property string statusText: {
        if (!available) return "Bluetooth недоступен"
        if (!enabled) return "Bluetooth выключен"
        if (anyConnected) return "Подключено устройств: " + connectedDevices.length
        return "Bluetooth включён"
    }

    function setEnabled(value: bool): void {
        if (adapter) adapter.enabled = value
    }

    function setScanning(value: bool): void {
        if (adapter && adapter.enabled) {
            adapter.discovering = value
        }
    }

    function deviceName(device: var): string {
        if (!device) return ""
        return device.name || device.deviceName || device.address || "Устройство"
    }

    function toggleDevice(device: var): void {
        if (!device) return
        if (device.connected) device.disconnect()
        else if (device.paired) device.connect()
        else device.pair()
    }

    function actionLabel(device: var): string {
        if (!device) return ""
        if (device.pairing) return "Сопряжение…"
        if (device.connected) return "Отключить"
        if (device.paired) return "Подключить"
        return "Сопрячь"
    }

    function deviceStatus(device: var): string {
        if (!device) return ""
        if (device.pairing) return "Сопряжение…"
        if (device.connected) return "Подключено"
        if (device.paired) return "Сопряжено"
        return "Доступно"
    }
}
