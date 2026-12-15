pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// CPU, memory and thermal telemetry.
// /proc and sysfs expose no change notifications, so this is the one place
// that polls. The interval is deliberately low-frequency and shared by all
// bar instances.
Singleton {
    id: root

    readonly property real cpuUsage: _cpuUsage
    readonly property real ramUsage: _ramUsage
    readonly property real memoryUsedGb: _memoryUsedGb
    readonly property real memoryTotalGb: _memoryTotalGb
    readonly property real temperature: _temperature

    readonly property string cpuDetail: Math.round(cpuUsage * 100) + "%"
    readonly property string ramDetail: memoryUsedGb.toFixed(1) + " / "
                                         + memoryTotalGb.toFixed(1) + " GB ("
                                         + Math.round(ramUsage * 100) + "%)"
    readonly property string temperatureDetail: isNaN(temperature)
                                                ? "Unavailable"
                                                : Math.round(temperature) + " °C"

    // Compact values shown in the bar next to each gauge. Units live in the
    // same fixed slot as the number so updates never change layout.
    readonly property string cpuValueText: _cpuReady
                                           ? Math.round(cpuUsage * 100) + "%"
                                           : "—"
    readonly property string memoryValueText: _ramReady
                                              ? memoryUsedGb.toFixed(1) + " GB"
                                              : "—"
    readonly property string temperatureValueText: !isNaN(temperature)
                                                   ? Math.round(temperature) + "°"
                                                   : "—"

    readonly property bool cpuReady: _cpuReady
    readonly property bool ramReady: _ramReady
    readonly property bool temperatureReady: !isNaN(temperature)

    // Critical thresholds for the soft red alert in the bar. Only a ready
    // metric can be critical, so unavailable sensors stay neutral.
    readonly property real cpuCriticalThreshold: 0.90
    readonly property real ramCriticalThreshold: 0.90
    readonly property real temperatureCriticalThreshold: 90
    readonly property bool cpuCritical: _cpuReady
                                        && _cpuUsage >= cpuCriticalThreshold
    readonly property bool ramCritical: _ramReady
                                        && _ramUsage >= ramCriticalThreshold
    readonly property bool temperatureCritical: !isNaN(_temperature)
                                                && _temperature
                                                   >= temperatureCriticalThreshold

    property real _cpuUsage: 0
    property real _ramUsage: 0
    property real _memoryUsedGb: 0
    property real _memoryTotalGb: 0
    property real _temperature: NaN
    property bool _cpuReady: false
    property bool _ramReady: false
    property real _prevTotal: 0
    property real _prevIdle: 0

    function prime() {
        statFile.reload();
        memFile.reload();
        tempFile.reload();
    }

    function readCpu(text) {
        const line = text.split("\n")[0].trim();
        if (!line.startsWith("cpu"))
            return;

        const parts = line.split(/\s+/).slice(1).map(Number);
        if (parts.length < 4)
            return;

        let total = 0;
        for (let i = 0; i < parts.length; i++)
            total += parts[i];
        const idle = parts[3] + (parts[4] || 0);

        if (_prevTotal > 0 && total > _prevTotal) {
            const deltaTotal = total - _prevTotal;
            const deltaIdle = idle - _prevIdle;
            const usage = 1 - deltaIdle / deltaTotal;
            _cpuUsage = Math.max(0, Math.min(1, usage));
            _cpuReady = true;
        }

        _prevTotal = total;
        _prevIdle = idle;
    }

    function readMemory(text) {
        const totalMatch = text.match(/MemTotal:\s+(\d+)\s+kB/);
        const availableMatch = text.match(/MemAvailable:\s+(\d+)\s+kB/);
        if (!totalMatch || !availableMatch)
            return;

        const totalKb = Number(totalMatch[1]);
        const availableKb = Number(availableMatch[1]);
        if (!(totalKb > 0))
            return;

        _memoryTotalGb = totalKb / 1048576;
        _memoryUsedGb = (totalKb - availableKb) / 1048576;
        _ramUsage = (totalKb - availableKb) / totalKb;
        _ramReady = true;
    }

    function readTemperature(text) {
        const value = Number(text.trim());
        // sysfs reports millidegrees Celsius.
        if (isFinite(value) && value > 0)
            _temperature = value / 1000;
        else
            _temperature = NaN;
    }

    FileView {
        id: statFile
        path: "/proc/stat"
        printErrors: false
        onLoaded: root.readCpu(text())
    }

    FileView {
        id: memFile
        path: "/proc/meminfo"
        printErrors: false
        onLoaded: root.readMemory(text())
    }

    // acpitz on the target laptop; unavailable is a valid state on systems
    // without an exposed thermal zone.
    FileView {
        id: tempFile
        path: "/sys/class/thermal/thermal_zone0/temp"
        printErrors: false
        onLoaded: root.readTemperature(text())
    }

    Timer {
        interval: 2000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: root.prime()
    }
}
