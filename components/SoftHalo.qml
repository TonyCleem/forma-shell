import QtQuick
import qs.theme

// Reusable soft radial light falloff for bar indicators.
// The light peaks at innerRadius, falls off through shared stops and reaches
// zero at outerRadius. hollow=true keeps the inside transparent (a halo
// around a ring); hollow=false fills the disc (dot halos, under the dot).
Item {
    id: root

    property color color: Theme.activity
    property real innerRadius: 4
    property real outerRadius: 8
    property real alpha: 0
    property bool hollow: false

    function rgba(c, a) {
        return "rgba(" + Math.round(c.r * 255) + ","
             + Math.round(c.g * 255) + ","
             + Math.round(c.b * 255) + "," + a + ")";
    }

    Canvas {
        id: canvas

        anchors.fill: parent

        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);

            if (root.alpha <= 0.001 || root.outerRadius <= root.innerRadius)
                return;

            const center = Math.min(width, height) / 2;
            const inner = Math.max(0, Math.min(root.innerRadius, root.outerRadius));
            const outer = root.outerRadius;
            const gradient = ctx.createRadialGradient(
                center, center, inner,
                center, center, outer);
            gradient.addColorStop(0.0, root.rgba(root.color, root.alpha));
            gradient.addColorStop(0.35,
                                 root.rgba(root.color, root.alpha * 0.52));
            gradient.addColorStop(0.7,
                                 root.rgba(root.color, root.alpha * 0.18));
            gradient.addColorStop(1.0, root.rgba(root.color, 0));

            ctx.fillStyle = gradient;
            ctx.beginPath();
            if (root.hollow && inner > 0) {
                ctx.arc(center, center, outer, 0, Math.PI * 2, false);
                ctx.arc(center, center, inner, 0, Math.PI * 2, true);
                ctx.fill();
            } else {
                ctx.arc(center, center, outer, 0, Math.PI * 2);
                ctx.fill();
            }
        }

        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
    }

    onAlphaChanged: canvas.requestPaint()
    onInnerRadiusChanged: canvas.requestPaint()
    onOuterRadiusChanged: canvas.requestPaint()
    onColorChanged: canvas.requestPaint()
    onHollowChanged: canvas.requestPaint()
    Component.onCompleted: canvas.requestPaint()
}
