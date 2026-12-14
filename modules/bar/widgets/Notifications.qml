import QtQuick
import qs.theme
import qs.services
import qs.components

// Notification counter. The circle geometry is fixed; the counter is censored
// at 99+ and a second click toggles Do Not Disturb (the future notification
// panel owns the primary click action).
CircleButton {
    id: root

    property var barWindow: null

    onClicked: {}
    onSecondaryClicked: NotificationService.doNotDisturb = !NotificationService.doNotDisturb

    Row {
        height: Metrics.islandHeight
        spacing: 2

        Item {
            width: 14
            height: Metrics.islandHeight

            Icon {
                anchors.centerIn: parent
                name: NotificationService.doNotDisturb ? "bellOff" : "bell"
                size: 14
                color: NotificationService.doNotDisturb
                       ? Theme.foregroundMuted : Theme.foreground
            }
        }

        Text {
            visible: !NotificationService.doNotDisturb && NotificationService.count > 0
            width: visible ? 16 : 0
            height: Metrics.islandHeight
            text: NotificationService.count > 99
                  ? "99+"
                  : String(NotificationService.count)
            color: Theme.foreground
            font.family: Typography.family
            font.pixelSize: Typography.labelSize
            font.weight: Typography.semibold
            font.features: ({ "tnum": 1 })
            horizontalAlignment: Text.AlignLeft
            verticalAlignment: Text.AlignVCenter
            textFormat: Text.PlainText
        }
    }

    Tooltip {
        parentWindow: root.barWindow
        anchorItem: root
        shown: root.hovered
        text: NotificationService.doNotDisturb
              ? "Do not disturb · right-click to disable"
              : (NotificationService.count > 0
                 ? NotificationService.count + " notifications · right-click for DND"
                 : "No notifications · right-click for DND")
    }
}
