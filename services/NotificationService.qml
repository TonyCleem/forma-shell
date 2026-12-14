pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

// Notification daemon and counter.
// Quickshell owns the org.freedesktop.Notifications name here; the bar only
// displays the number of tracked notifications. DND is part of the service
// contract so a future notification panel can toggle it.
Singleton {
    id: root

    property bool doNotDisturb: false

    readonly property int count: server.trackedNotifications.values.length

    function dismissAll() {
        const list = server.trackedNotifications.values.slice();
        for (let i = 0; i < list.length; i++)
            list[i].dismiss();
    }

    NotificationServer {
        id: server
        keepOnReload: true
        bodySupported: true
        actionsSupported: true
        imageSupported: false

        onNotification: notification => {
            if (root.doNotDisturb) {
                notification.expire();
                return;
            }
            notification.tracked = true;
        }
    }

    // Small, stable control surface for the future notification/control
    // centre modules and for desktop automation.
    IpcHandler {
        target: "forma.notifications"

        function toggleDnd() {
            root.doNotDisturb = !root.doNotDisturb;
        }

        function setDnd(value: bool) {
            root.doNotDisturb = value;
        }

        function dismissAll() {
            root.dismissAll();
        }
    }
}
