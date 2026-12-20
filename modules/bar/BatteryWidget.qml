import QtQuick
import "../../themes"
import "../../components"

IconButton {
    id: root

    required property var battery
    property bool activeState: false

    barItem: true
    icon: battery ? battery.barIcon : "battery"
    label: battery && battery.available
        ? "Батарея: " + battery.percent + "%, " + battery.statusText
        : "Батарея недоступна"
    active: activeState
    restColor: battery && battery.available ? Theme.colors.ink : Theme.colors.inkFaint
}
