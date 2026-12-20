import QtQuick
import "../../themes"
import "../../components"
import "../../core/WheelScroll.js" as WheelScroll

IconButton {
    id: root

    required property var audio
    property bool activeState: false
    property var wheelState: WheelScroll.createState()

    barItem: true
    wheelEnabled: root.audio ? root.audio.available : false
    icon: root.audio ? root.audio.barIcon : "volume-x"
    label: {
        if (!root.audio || !root.audio.available) return "Звук недоступен"
        const device = root.audio.activeOutputLabel || root.audio.sinkName || "Аудиовыход"
        const state = root.audio.muted ? "звук выключен" : root.audio.percent + "%"
        return "Звук: " + device + ", " + state
    }
    active: root.activeState
    restColor: root.audio && root.audio.available ? Theme.colors.ink : Theme.colors.inkFaint
    onWheeled: wheel => {
        if (!root.audio || !root.audio.available) return
        const steps = WheelScroll.consumeStep(wheel, root.wheelState,
            WheelScroll.STEP_PIXELS, 0)
        if (steps !== 0)
            root.audio.setPercent(Math.round(root.audio.percent) + steps * 5)
        wheel.accepted = true
    }
}
