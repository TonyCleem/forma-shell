import QtQuick
import "../../themes"
import "../../components"
import "../../core/WheelScroll.js" as WheelScroll

IconButton {
    id: root

    required property var brightness
    required property string screenName
    property bool activeState: false
    property var wheelState: WheelScroll.createState()

    readonly property bool available: root.brightness
        ? root.brightness.availableFor(root.screenName) : false
    readonly property int percent: root.brightness
        ? root.brightness.percentFor(root.screenName) : 0

    barItem: true
    wheelEnabled: root.available
    icon: !root.available ? "sun-dim"
        : root.percent <= 33 ? "sun-dim"
        : root.percent <= 66 ? "sun-medium" : "sun"
    label: "Яркость: " + (root.available ? root.percent + "%"
        : "недоступна для этого дисплея")
    active: root.activeState
    restColor: root.available ? Theme.colors.ink : Theme.colors.inkFaint
    onWheeled: wheel => {
        if (!root.brightness || !root.available) return
        const steps = WheelScroll.consumeStep(wheel, root.wheelState,
            WheelScroll.STEP_PIXELS, 0)
        if (steps !== 0)
            root.brightness.setPercent(root.screenName, root.percent + steps * 5)
        wheel.accepted = true
    }
}
