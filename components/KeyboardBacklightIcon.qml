import QtQuick
import "../themes"

Canvas {
    id: root

    property string backlightState: "off"
    property color color: Theme.colors.ink
    property real size: Theme.metrics.iconSize

    implicitWidth: size
    implicitHeight: size
    width: size
    height: size

    onBacklightStateChanged: requestPaint()
    onColorChanged: requestPaint()
    onSizeChanged: requestPaint()
    onPaint: {
        const ctx = getContext("2d")
        ctx.clearRect(0, 0, width, height)
        const factor = root.size > 0 ? root.size / 24 : 1
        ctx.save()
        ctx.scale(factor, factor)
        ctx.strokeStyle = root.color
        ctx.lineWidth = 2
        ctx.lineCap = "round"
        ctx.lineJoin = "round"

        // Keyboard base
        ctx.beginPath()
        const x = 3, y = 12.5, w = 18, h = 8.5, r = 2
        ctx.moveTo(x + r, y)
        ctx.lineTo(x + w - r, y)
        ctx.quadraticCurveTo(x + w, y, x + w, y + r)
        ctx.lineTo(x + w, y + h - r)
        ctx.quadraticCurveTo(x + w, y + h, x + w - r, y + h)
        ctx.lineTo(x + r, y + h)
        ctx.quadraticCurveTo(x, y + h, x, y + h - r)
        ctx.lineTo(x, y + r)
        ctx.quadraticCurveTo(x, y, x + r, y)
        ctx.closePath()
        ctx.stroke()

        // Keys and spacebar
        ctx.lineWidth = 1.8
        for (let index = 0; index < 4; ++index) {
            const keyX = 7 + index * 3.3
            ctx.beginPath()
            ctx.moveTo(keyX, 15.3)
            ctx.lineTo(keyX, 15.8)
            ctx.stroke()
        }
        ctx.beginPath()
        ctx.moveTo(8, 18)
        ctx.lineTo(16, 18)
        ctx.stroke()

        ctx.lineWidth = 2
        if (root.backlightState === "off") {
            ctx.beginPath()
            ctx.moveTo(4.5, 4.5)
            ctx.lineTo(19.5, 19.5)
            ctx.stroke()
        } else if (root.backlightState === "low") {
            ctx.beginPath()
            ctx.moveTo(12, 10)
            ctx.lineTo(12, 5.5)
            ctx.stroke()
        } else {
            ctx.beginPath()
            ctx.moveTo(12, 10)
            ctx.lineTo(12, 3)
            ctx.stroke()
            ctx.beginPath()
            ctx.moveTo(8.6, 9.8)
            ctx.lineTo(6.2, 6.2)
            ctx.stroke()
            ctx.beginPath()
            ctx.moveTo(15.4, 9.8)
            ctx.lineTo(17.8, 6.2)
            ctx.stroke()
        }

        ctx.restore()
    }
}
