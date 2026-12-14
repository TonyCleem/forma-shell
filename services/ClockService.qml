pragma Singleton

import QtQuick
import Quickshell

// Clock source. SystemClock updates on minute boundaries; no custom timer is
// needed and no peripheral widget can drift out of sync.
Singleton {
    id: root

    readonly property SystemClock clock: SystemClock {
        precision: SystemClock.Minutes
    }

    readonly property string timeText: Qt.formatDateTime(clock.date, "HH:mm")
    readonly property string dateText: Qt.formatDateTime(clock.date, "ddd d")
}
