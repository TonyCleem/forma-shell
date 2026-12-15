import QtQuick
import qs.theme
import qs.components

// Compact arc gauge used by the telemetry capsule.
// Geometry is fixed; only the arc sweep changes, so values never move the bar.
Item {
    id: root

    property real value: 0
    property color accent: Theme.primary
    property color iconColor: Theme.foreground
    property color trackColor: Theme.withAlpha(Theme.foreground, Theme.opacityTrack)
    property string icon: ""

    implicitWidth: Metrics.gaugeSize
    implicitHeight: Metrics.gaugeSize

    onValueChanged: canvas.requestPaint()
    onAccentChanged: canvas.requestPaint()
    onTrackColorChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.fill: parent
        antialiasing: true
        renderStrategy: Canvas.Cooperative

        onPaint: {
            const ctx = getContext("2d");
            const size = Math.min(width, height);
            if (size <= 0)
                return;
            ctx.clearRect(0, 0, width, height);

            const center = size / 2;
            const radius = center - Metrics.gaugeStroke / 2
                         - Metrics.gaugeCanvasInset;
            // Full circular track starting at 12 o'clock, clockwise; round
            // caps keep every intermediate arc value a clean pill end.
            const start = -Math.PI / 2;
            const sweep = Math.PI * 2;

            ctx.lineWidth = Metrics.gaugeStroke;
            ctx.lineCap = "round";

            ctx.beginPath();
            ctx.strokeStyle = root.trackColor;
            ctx.arc(center, center, radius, 0, sweep);
            ctx.stroke();

            const clamped = Math.max(0, Math.min(1, root.value));
            if (clamped > 0.01) {
                ctx.beginPath();
                ctx.strokeStyle = root.accent;
                ctx.arc(center, center, radius, start, start + sweep * clamped);
                ctx.stroke();
            }
        }
    }

    Icon {
        anchors.centerIn: parent
        name: root.icon
        size: Metrics.gaugeIconSize
        color: root.iconColor
    }
}
