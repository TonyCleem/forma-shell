pragma Singleton

import QtQuick
import Quickshell

// Declarative values used by the shell. This file contains configuration only;
// services perform system access and widgets never read it directly for I/O.
Singleton {
    id: root

    // Weather location for wttr.in. Empty means "let the service geolocate by IP".
    property string weatherLocation: ""

    // How often weather is refreshed, in seconds. The request is cheap and
    // weather changes slowly; this is not a UI animation timer.
    property int weatherRefreshSeconds: 900

    // Launcher command used by the bar search button.
    property list<string> launcherCommand: ["fuzzel"]
}
