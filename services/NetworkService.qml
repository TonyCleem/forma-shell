import QtQuick
import Quickshell
import Quickshell.Networking

Scope {
    id: root

    readonly property var devices: Networking.devices.values
    readonly property var wifiDevice: devices.find(device => device.type === DeviceType.Wifi) ?? null
    readonly property var wiredDevices: devices.filter(device => device.type === DeviceType.Wired) ?? []
    readonly property var connectedWired: wiredDevices.find(device => device.connected) ?? null
    readonly property bool wifiAvailable: wifiDevice !== null
    readonly property bool available: wifiAvailable || wiredDevices.length > 0
    readonly property bool wifiEnabled: Networking.wifiEnabled
    readonly property bool wifiHardwareEnabled: Networking.wifiHardwareEnabled
    readonly property bool wiredConnected: connectedWired !== null
    readonly property var connectedWifi: {
        if (!wifiDevice) return null
        return wifiDevice.networks.values.find(network => network.connected) ?? null
    }
    readonly property bool connected: wiredConnected || connectedWifi !== null
    readonly property int signalPercent: connectedWifi
        ? Math.round(Math.max(0, Math.min(1, connectedWifi.signalStrength)) * 100) : 0
    readonly property int connectivity: Networking.connectivity

    readonly property string connectionName: {
        if (wiredConnected) return "Ethernet"
        if (connectedWifi) return connectedWifi.name || "Wi-Fi"
        if (!available) return "Сеть недоступна"
        if (wifiAvailable && !wifiEnabled) return "Wi-Fi выключен"
        return "Нет подключения"
    }

    readonly property string connectionDetail: {
        if (wiredConnected) return connectedWired.name || "Проводное подключение"
        if (connectedWifi) return signalPercent + "% сигнала"
        if (wifiAvailable && wifiEnabled && !wifiHardwareEnabled) return "Адаптер отключён"
        return ""
    }

    readonly property string barIcon: {
        if (wiredConnected) return "ethernet-port"
        if (!available || !wifiAvailable || !wifiEnabled) return "wifi-off"
        if (!connectedWifi) return "wifi-zero"
        return wifiIconFor(signalPercent)
    }

    readonly property var networks: {
        if (!wifiDevice) return []
        const list = wifiDevice.networks.values.slice()
        list.sort((first, second) => {
            if (first.connected !== second.connected) return first.connected ? -1 : 1
            if (first.known !== second.known) return first.known ? -1 : 1
            const signal = second.signalStrength - first.signalStrength
            if (signal !== 0) return signal
            return String(first.name ?? "").localeCompare(String(second.name ?? ""))
        })
        return list
    }

    function wifiIconFor(percent: int): string {
        if (percent >= 70) return "wifi"
        if (percent >= 35) return "wifi-high"
        if (percent > 0) return "wifi-low"
        return "wifi-zero"
    }

    function setWifiEnabled(value: bool): void {
        if (wifiAvailable) Networking.wifiEnabled = value
    }

    function connectNetwork(network: var, password: string): void {
        if (!network) return
        if (password && password.length > 0) network.connectWithPsk(password)
        else network.connect()
    }

    function disconnectNetwork(network: var): void {
        if (!network || !network.connected) return
        if (network.device) network.device.disconnect()
        else network.disconnect()
    }

    function needsPassword(network: var): bool {
        if (!network) return false
        if (network.known) return false
        return network.security !== WifiSecurityType.Open && network.security !== WifiSecurityType.Owe
    }

    function isSecured(network: var): bool {
        if (!network) return false
        return network.security !== WifiSecurityType.Open && network.security !== WifiSecurityType.Owe
    }

    function isConnecting(network: var): bool {
        if (!network) return false
        return network.state === ConnectionState.Connecting || network.stateChanging === true
    }

    function disconnectWired(): void {
        if (connectedWired) connectedWired.disconnect()
    }
}
