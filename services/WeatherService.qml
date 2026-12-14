pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Local weather from wttr.in. Network access is centralized here; widgets only
// receive text and a condition key. Failures are exposed as `available:false`
// and never replaced with invented values.
Singleton {
    id: root

    readonly property bool available: _hasData && !_stale
    readonly property bool loading: process.running
    readonly property string temperature: _hasData ? _temperature : ""
    readonly property string temperatureText: _hasData ? _temperature + "°" : "—"
    readonly property string condition: _condition
    readonly property string conditionKey: _conditionKey
    readonly property string location: _location
    readonly property string detail: {
        if (loading && !_hasData)
            return "Loading weather…";
        if (!_hasData)
            return "Weather unavailable";
        if (_stale)
            return _location + " · " + _condition + " · stale";
        return _location + " · " + _condition;
    }

    property bool _hasData: false
    property bool _stale: false
    property string _temperature: ""
    property string _condition: ""
    property string _conditionKey: "cloud"
    property string _location: ""
    property string _autoCity: ""

    Process {
        id: timezoneProcess
        command: ["readlink", "-f", "/etc/localtime"]
        running: true

        stdout: StdioCollector {
            id: timezoneOut
            waitForEnd: true
        }

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                return;
            const path = timezoneOut.text.trim();
            const marker = "/zoneinfo/";
            const index = path.indexOf(marker);
            if (index < 0)
                return;
            const parts = path.slice(index + marker.length).split("/").filter(part => part.length > 0);
            if (parts.length > 0)
                root._autoCity = parts[parts.length - 1].replace(/_/g, " ");
        }
    }

    function defaultLocation() {
        return _autoCity;
    }

    function requestUrl(useConfigured) {
        if (ShellConfig.weatherLocation.length > 0)
            return "https://wttr.in/" + encodeURIComponent(ShellConfig.weatherLocation) + "?format=j1";
        if (useConfigured)
            return "https://wttr.in/" + encodeURIComponent(defaultLocation()) + "?format=j1";
        return "https://wttr.in/?format=j1";
    }

    function refresh() {
        if (process.running)
            return;
        process.command = ["curl", "-fsS", "--max-time", "15", requestUrl(true)];
        process.running = true;
    }

    function handlePayload(payload) {
        if (!payload || payload.length === 0) {
            fail();
            return;
        }

        try {
            const data = JSON.parse(payload);
            const current = data.current_condition && data.current_condition[0];
            if (!current)
                throw new Error("missing current_condition");

            const temp = Number(current.temp_C);
            if (!isFinite(temp))
                throw new Error("missing temp_C");

            _temperature = String(Math.round(temp));
            _condition = current.weatherDesc && current.weatherDesc[0]
                         ? String(current.weatherDesc[0].value).trim()
                         : "";
            _conditionKey = iconForCode(Number(current.weatherCode));
            const areaName = data.nearest_area && data.nearest_area[0]
                             && data.nearest_area[0].areaName
                             ? String(data.nearest_area[0].areaName[0].value)
                             : "";
            const requested = ShellConfig.weatherLocation.length > 0
                              ? ShellConfig.weatherLocation
                              : _autoCity;
            _location = requested.length > 0 ? requested : areaName;
            _hasData = true;
            _stale = false;
        } catch (e) {
            fail();
        }
    }

    function fail() {
        if (_hasData) {
            // Keep the last real reading but mark it clearly as stale.
            _stale = true;
        } else {
            _hasData = false;
            _stale = true;
        }
    }

    function iconForCode(code) {
        if (code === 113)
            return "sun";
        if (code === 116)
            return "cloudSun";
        if (code === 119 || code === 122)
            return "cloud";
        if (code === 143 || code === 248 || code === 260)
            return "fog";
        if (code === 200 || code === 386 || code === 389 || code === 392 || code === 395)
            return "thunder";
        if ((code >= 179 && code <= 230) || (code >= 317 && code <= 338)
                || (code >= 350 && code <= 377))
            return "snow";
        if ((code >= 176 && code <= 185) || (code >= 263 && code <= 314)
                || (code >= 353 && code <= 359))
            return "rain";
        return "cloud";
    }

    Process {
        id: process
        command: ["curl", "-fsS", "--max-time", "15", root.requestUrl(true)]
        running: false

        stdout: StdioCollector {
            id: stdout
            waitForEnd: true
        }

        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0)
                root.handlePayload(stdout.text);
            else
                root.fail();
        }
    }

    Timer {
        id: startupWeather
        interval: 700
        repeat: false
        running: true
        onTriggered: root.refresh()
    }

    Timer {
        interval: ShellConfig.weatherRefreshSeconds * 1000
        repeat: true
        running: true
        triggeredOnStart: false
        onTriggered: root.refresh()
    }
}
