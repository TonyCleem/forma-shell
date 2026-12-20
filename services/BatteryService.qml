import QtQuick
import Quickshell
import Quickshell.Services.UPower

Scope {
    id: root

    readonly property var device: {
        const devices = UPower.devices.values
        for (const item of devices) {
            if (item.isLaptopBattery && item.isPresent) return item
        }
        const display = UPower.displayDevice
        if (display && display.isPresent && display.isLaptopBattery) return display
        return null
    }

    readonly property bool available: device !== null
    readonly property real level: {
        if (!device) return 0
        const value = 100 * Number(device.percentage)
        if (!Number.isFinite(value)) return 0
        return Math.max(0, Math.min(100, value))
    }
    readonly property int percent: Math.round(level)
    readonly property int state: device ? device.state : UPowerDeviceState.Unknown
    readonly property bool charging: state === UPowerDeviceState.Charging
        || state === UPowerDeviceState.PendingCharge
    readonly property bool discharging: state === UPowerDeviceState.Discharging
        || state === UPowerDeviceState.PendingDischarge
    readonly property bool onBattery: UPower.onBattery
    readonly property bool externalPower: !UPower.onBattery
    readonly property string modelName: device && device.model ? String(device.model) : ""
    readonly property string nativePath: device && device.nativePath ? String(device.nativePath) : ""

    readonly property string statusText: {
        if (!available) return "Батарея не найдена"
        if (state === UPowerDeviceState.Charging) return "Заряжается"
        if (state === UPowerDeviceState.Discharging) return "От батареи"
        if (state === UPowerDeviceState.FullyCharged) return "Зарядка завершена"
        if (state === UPowerDeviceState.PendingCharge) return "Ожидает зарядки"
        if (state === UPowerDeviceState.PendingDischarge) return "Ожидает разрядки"
        if (state === UPowerDeviceState.Empty) return "Батарея разряжена"
        return onBattery ? "От батареи" : "От сети"
    }

    readonly property string barIcon: {
        if (!available) return "battery"
        if (charging) return "battery-charging"
        if (percent <= 20) return "battery-low"
        if (percent <= 60) return "battery-medium"
        return "battery-full"
    }
}
