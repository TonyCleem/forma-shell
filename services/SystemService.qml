pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

// Aggregates the system indicators shown in one capsule.
// Widgets consume booleans and short labels; they never talk to D-Bus,
// BlueZ, NetworkManager, PipeWire or sysfs directly.
Singleton {
    id: root

    // ── Network ──────────────────────────────────────────────────────────
    readonly property var networkDevices: Networking.devices.values || []

    readonly property var connectedNetworkDevice: {
        const devices = root.networkDevices;
        for (let i = 0; i < devices.length; i++) {
            if (devices[i].connected)
                return devices[i];
        }
        return null;
    }

    readonly property bool networkAvailable: networkDevices.length > 0
    readonly property bool networkConnected: connectedNetworkDevice !== null
    readonly property bool networkIsWifi: connectedNetworkDevice !== null
                                            && connectedNetworkDevice.type === DeviceType.Wifi
    readonly property string networkName: {
        const device = connectedNetworkDevice;
        if (!device)
            return "";
        try {
            const networks = device.networks.values || [];
            for (let i = 0; i < networks.length; i++) {
                if (networks[i].connected)
                    return networks[i].name;
            }
        } catch (e) {
            // Wired devices have no network list.
        }
        return device.name || "";
    }
    readonly property string networkDetail: {
        if (!networkAvailable)
            return "Network unavailable";
        if (!networkConnected)
            return Networking.wifiEnabled ? "Not connected" : "Wi-Fi disabled";
        return (networkIsWifi ? "Wi-Fi" : "Ethernet")
               + (networkName.length > 0 ? " · " + networkName : "");
    }

    // ── Bluetooth ────────────────────────────────────────────────────────
    readonly property var bluetoothAdapter: Bluetooth.defaultAdapter
    readonly property bool bluetoothAvailable: bluetoothAdapter !== null
    readonly property bool bluetoothEnabled: bluetoothAdapter !== null && bluetoothAdapter.enabled
    readonly property int bluetoothConnectedCount: {
        if (!bluetoothAdapter)
            return 0;
        let count = 0;
        const devices = bluetoothAdapter.devices.values || [];
        for (let i = 0; i < devices.length; i++) {
            if (devices[i].connected)
                count++;
        }
        return count;
    }
    readonly property bool bluetoothConnected: bluetoothConnectedCount > 0
    readonly property string bluetoothDetail: {
        if (!bluetoothAvailable)
            return "Bluetooth unavailable";
        if (!bluetoothEnabled)
            return "Bluetooth off";
        return bluetoothConnectedCount > 0
               ? "Bluetooth · " + bluetoothConnectedCount + " connected"
               : "Bluetooth on";
    }

    // ── Audio ────────────────────────────────────────────────────────────
    readonly property var audioSink: Pipewire.defaultAudioSink
    readonly property var audioSinkAudio: audioSink ? audioSink.audio : null
    readonly property bool audioAvailable: audioSinkAudio !== null
    readonly property real volume: audioSinkAudio && audioSinkAudio.volume !== undefined
                                   ? audioSinkAudio.volume : 0
    readonly property int volumePercent: audioAvailable ? Math.round(volume * 100) : -1
    readonly property bool volumeMuted: audioAvailable && audioSinkAudio.muted
    readonly property string volumeDetail: {
        if (!audioAvailable)
            return "Audio unavailable";
        return volumeMuted ? "Muted" : "Volume " + volumePercent + "%";
    }

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink]
    }

    // ── Brightness ───────────────────────────────────────────────────────
    property string backlightDir: ""
    property real _brightnessRaw: -1
    property real _brightnessMax: -1
    readonly property bool brightnessAvailable: _brightnessRaw >= 0 && _brightnessMax > 0
    readonly property int brightnessPercent: brightnessAvailable
                                             ? Math.round(_brightnessRaw / _brightnessMax * 100) : -1
    readonly property string brightnessDetail: brightnessAvailable
                                               ? "Brightness " + brightnessPercent + "%"
                                               : "Brightness unavailable"

    function readBrightness(text) {
        const value = Number(text.trim());
        if (isFinite(value) && value >= 0)
            _brightnessRaw = value;
    }

    function readBrightnessMax(text) {
        const value = Number(text.trim());
        if (isFinite(value) && value > 0)
            _brightnessMax = value;
    }

    Process {
        id: backlightFinder
        command: ["sh", "-c", "for d in /sys/class/backlight/*; do if [ -r \"$d/brightness\" ]; then printf '%s\\n' \"$d\"; break; fi; done"]
        running: true

        stdout: StdioCollector {
            id: backlightOut
            waitForEnd: true
        }

        onExited: (exitCode, exitStatus) => {
            const dir = backlightOut.text.trim();
            if (exitCode === 0 && dir.length > 0) {
                root.backlightDir = dir;
                brightnessFile.path = dir + "/brightness";
                brightnessMaxFile.path = dir + "/max_brightness";
            }
        }
    }

    FileView {
        id: brightnessFile
        path: ""
        watchChanges: true
        printErrors: false
        onLoaded: root.readBrightness(text())
        onFileChanged: reload()
    }

    FileView {
        id: brightnessMaxFile
        path: ""
        printErrors: false
        onLoaded: root.readBrightnessMax(text())
    }

    // ── Battery ──────────────────────────────────────────────────────────
    readonly property var batteryDevice: {
        const devices = UPower.devices.values || [];
        for (let i = 0; i < devices.length; i++) {
            if (devices[i].isLaptopBattery)
                return devices[i];
        }
        return null;
    }
    readonly property bool batteryAvailable: batteryDevice !== null && batteryDevice.isPresent
    readonly property int batteryPercent: batteryAvailable
                                              ? Math.round(batteryDevice.percentage <= 1
                                                           ? batteryDevice.percentage * 100
                                                           : batteryDevice.percentage)
                                              : -1
    readonly property bool batteryCharging: batteryAvailable
                                             && (batteryDevice.state === UPowerDeviceState.Charging
                                                 || batteryDevice.state === UPowerDeviceState.PendingCharge)
    readonly property bool batteryFull: batteryAvailable
                                        && batteryDevice.state === UPowerDeviceState.FullyCharged
    readonly property string batteryDetail: {
        if (!batteryAvailable)
            return "No battery";
        if (batteryFull)
            return "Battery " + batteryPercent + "% · fully charged";
        if (batteryCharging)
            return "Battery " + batteryPercent + "% · charging";
        return "Battery " + batteryPercent + "%";
    }
}
