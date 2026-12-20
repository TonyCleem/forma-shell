import QtQuick
import QtQuick.Layouts
import "../../themes"
import "../../components"

BarButton {
    id: root

    property var weather: null

    readonly property string weatherText: weather && weather.available ? weather.temperature : "—"
    readonly property string weatherIconName: weather && weather.available ? weather.icon : "cloud"
    readonly property string conditionText: weather && weather.available ? weather.condition : "Погода недоступна"
    readonly property string locationText: weather
        ? (weather.locationMode === "manual" ? (weather.locationLabel || weather.locationQuery)
            : (weather.resolvedLocation || "по IP")) : ""

    accessibleName: "Погода: " + weatherText + ", " + conditionText
        + (locationText.length > 0 ? ", " + locationText : "")
    accessibleDescription: "Выбрать локацию"

    Icon {
        Layout.alignment: Qt.AlignVCenter
        name: root.weatherIconName
        color: Theme.colors.ink
        size: Theme.metrics.controlIconSize
    }

    Text {
        Layout.alignment: Qt.AlignVCenter
        text: root.weatherText
        color: Theme.colors.ink
        font.family: Theme.typography.mono
        font.pixelSize: Theme.typography.captionSize
        font.weight: Theme.typography.weightMedium
    }
}
