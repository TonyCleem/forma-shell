import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../themes"
import "../../components"

BarButton {
    id: root

    readonly property var dateLocale: Qt.locale("ru_RU")
    readonly property string dateText: clock.date.toLocaleDateString(dateLocale, "ddd, d MMM")

    accessibleName: "Дата: " + dateText
    accessibleDescription: "Открыть календарь"

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Text {
        Layout.alignment: Qt.AlignVCenter
        text: root.dateText
        color: Theme.colors.inkMuted
        font.family: Theme.typography.sans
        font.pixelSize: Theme.typography.dateSize
        font.weight: Theme.typography.weightRegular
    }
}
