import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../themes"
import "../../components"

BarButton {
    id: root

    readonly property string timeText: Qt.formatDateTime(clock.date, "HH:mm")

    accessibleName: "Время: " + timeText
    accessibleDescription: "Открыть центр управления"

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Text {
        Layout.alignment: Qt.AlignVCenter
        text: root.timeText
        color: Theme.colors.ink
        font.family: Theme.typography.mono
        font.pixelSize: Theme.typography.timeSize
        font.weight: Theme.typography.weightMedium
    }
}
