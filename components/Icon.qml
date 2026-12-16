import QtQuick
import Quickshell
import qs.theme

// Monochrome line icon set drawn in a 24x24 optical grid.
// Using one drawing system keeps stroke weight and visual centering consistent
// across the bar instead of mixing icon fonts with different metrics.
Item {
    id: root

    property string name: ""
    property color color: Theme.foreground
    property real size: Metrics.iconSize
    property real strokeWidth: 2.0
    property real level: 1.0
    property bool charging: false
    property bool unavailable: false

    implicitWidth: size
    implicitHeight: size

    onNameChanged: canvas.requestPaint()
    onColorChanged: canvas.requestPaint()
    onLevelChanged: canvas.requestPaint()
    onChargingChanged: canvas.requestPaint()
    onUnavailableChanged: canvas.requestPaint()
    onSizeChanged: canvas.requestPaint()

    readonly property Item canvasItem: canvas

    Canvas {
        id: canvas
        anchors.fill: parent
        antialiasing: true
        renderStrategy: Canvas.Cooperative

        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            if (width <= 0 || height <= 0)
                return;

            ctx.save();
            ctx.scale(width / 24, height / 24);
            ctx.strokeStyle = root.color;
            ctx.fillStyle = root.color;
            ctx.lineWidth = root.strokeWidth;
            ctx.lineCap = "round";
            ctx.lineJoin = "round";
            root.paint(ctx);
            ctx.restore();
        }
    }

    function line(ctx, x1, y1, x2, y2) {
        ctx.beginPath();
        ctx.moveTo(x1, y1);
        ctx.lineTo(x2, y2);
        ctx.stroke();
    }

    function poly(ctx, points, close, fill) {
        ctx.beginPath();
        ctx.moveTo(points[0], points[1]);
        for (let i = 2; i < points.length; i += 2)
            ctx.lineTo(points[i], points[i + 1]);
        if (close)
            ctx.closePath();
        if (fill)
            ctx.fill();
        else
            ctx.stroke();
    }

    function circle(ctx, x, y, r, fill) {
        ctx.beginPath();
        ctx.arc(x, y, r, 0, Math.PI * 2);
        if (fill)
            ctx.fill();
        else
            ctx.stroke();
    }

    function roundRect(ctx, x, y, w, h, r) {
        ctx.beginPath();
        ctx.moveTo(x + r, y);
        ctx.arcTo(x + w, y, x + w, y + h, r);
        ctx.arcTo(x + w, y + h, x, y + h, r);
        ctx.arcTo(x, y + h, x, y, r);
        ctx.arcTo(x, y, x + w, y, r);
        ctx.closePath();
    }

    // Rounded convex polygon with one consistent corner radius. Used by the
    // filled media glyphs so every corner has the same tangent geometry.
    function roundedPoly(ctx, points, radius) {
        const count = points.length / 2;
        ctx.beginPath();
        for (let i = 0; i < count; i++) {
            const x = points[i * 2];
            const y = points[i * 2 + 1];
            const pi = (i - 1 + count) % count;
            const ni = (i + 1) % count;
            const px = points[pi * 2];
            const py = points[pi * 2 + 1];
            const nx = points[ni * 2];
            const ny = points[ni * 2 + 1];
            const pvx = px - x;
            const pvy = py - y;
            const nvx = nx - x;
            const nvy = ny - y;
            const pl = Math.max(0.0001, Math.hypot(pvx, pvy));
            const nl = Math.max(0.0001, Math.hypot(nvx, nvy));
            const d = Math.min(radius, pl * 0.45, nl * 0.45);
            const ax = x + pvx / pl * d;
            const ay = y + pvy / pl * d;
            const bx = x + nvx / nl * d;
            const by = y + nvy / nl * d;
            if (i === 0)
                ctx.moveTo(ax, ay);
            else
                ctx.lineTo(ax, ay);
            ctx.quadraticCurveTo(x, y, bx, by);
        }
        ctx.closePath();
    }

    function paint(ctx) {
        switch (name) {
        case "terminal":
            roundRect(ctx, 3, 4.5, 18, 15, 3);
            ctx.stroke();
            poly(ctx, [7, 9.5, 10, 12, 7, 14.5]);
            line(ctx, 12, 15, 16, 15);
            break;

        case "compass":
            circle(ctx, 12, 12, 8.5);
            poly(ctx, [15.5, 8.5, 13.4, 13.4, 8.5, 15.5, 10.6, 10.6], true);
            break;

        case "folder":
            ctx.beginPath();
            ctx.moveTo(3.5, 18.5);
            ctx.lineTo(3.5, 7);
            ctx.quadraticCurveTo(3.5, 5, 5.5, 5);
            ctx.lineTo(9.2, 5);
            ctx.lineTo(11.2, 7.5);
            ctx.lineTo(18.5, 7.5);
            ctx.quadraticCurveTo(20.5, 7.5, 20.5, 9.5);
            ctx.lineTo(20.5, 16.5);
            ctx.quadraticCurveTo(20.5, 18.5, 18.5, 18.5);
            ctx.closePath();
            ctx.stroke();
            break;

        case "chat":
        case "bubble":
            ctx.beginPath();
            roundRect(ctx, 4, 4.5, 16, 12.5, 3.5);
            ctx.stroke();
            poly(ctx, [8.5, 17, 8.5, 20, 12.5, 17]);
            if (name === "bubble") {
                circle(ctx, 8.5, 10.7, 0.9, true);
                circle(ctx, 12, 10.7, 0.9, true);
                circle(ctx, 15.5, 10.7, 0.9, true);
            } else {
                line(ctx, 8.5, 9.5, 15.5, 9.5);
                line(ctx, 8.5, 12.5, 13, 12.5);
            }
            break;

        case "spark":
            poly(ctx, [12, 3.5, 13.9, 9.8, 20.5, 12, 13.9, 14.2, 12, 20.5, 10.1, 14.2, 3.5, 12, 10.1, 9.8], true, true);
            circle(ctx, 18.5, 18.5, 1.3, true);
            break;

        case "settings":
            circle(ctx, 12, 12, 3.2);
            for (let i = 0; i < 8; i++) {
                const a = i * Math.PI / 4;
                const x1 = 12 + Math.cos(a) * 6.1;
                const y1 = 12 + Math.sin(a) * 6.1;
                const x2 = 12 + Math.cos(a) * 9.1;
                const y2 = 12 + Math.sin(a) * 9.1;
                line(ctx, x1, y1, x2, y2);
            }
            break;

        case "home":
            poly(ctx, [3.5, 11, 12, 4, 20.5, 11]);
            poly(ctx, [5.5, 9.5, 5.5, 20, 18.5, 20, 18.5, 9.5]);
            poly(ctx, [10, 20, 10, 14, 14, 14, 14, 20]);
            break;

        case "bookmark":
            poly(ctx, [7, 4, 17, 4, 17, 20, 12, 16.5, 7, 20], true);
            break;

        case "image":
            roundRect(ctx, 3.5, 5, 17, 14, 3);
            ctx.stroke();
            circle(ctx, 8.8, 9.4, 1.3, true);
            poly(ctx, [5, 17, 10.2, 11.8, 13.8, 15.2, 16, 13, 19.2, 16.2]);
            break;

        case "video":
            roundRect(ctx, 3, 5.5, 14, 13, 3);
            ctx.stroke();
            poly(ctx, [17, 10, 21, 7.5, 21, 16.5, 17, 14]);
            break;

        case "search":
            circle(ctx, 10.5, 10.5, 6.2);
            line(ctx, 15.1, 15.1, 20, 20);
            break;

        case "wifi":
            ctx.beginPath();
            ctx.arc(12, 18.2, 3.2, -Math.PI * 0.76, -Math.PI * 0.24);
            ctx.stroke();
            ctx.beginPath();
            ctx.arc(12, 18.2, 6.6, -Math.PI * 0.76, -Math.PI * 0.24);
            ctx.stroke();
            ctx.beginPath();
            ctx.arc(12, 18.2, 10, -Math.PI * 0.76, -Math.PI * 0.24);
            ctx.stroke();
            circle(ctx, 12, 18.4, 1.15, true);
            break;

        case "bluetooth":
            line(ctx, 12, 3.5, 12, 20.5);
            poly(ctx, [12, 3.5, 17, 7.5, 7, 16]);
            poly(ctx, [12, 20.5, 17, 16.5, 7, 8]);
            break;

        case "volume":
        case "volumeMuted":
            poly(ctx, [3.5, 9.5, 7.2, 9.5, 11.5, 5.5, 11.5, 18.5, 7.2, 14.5, 3.5, 14.5], true);
            ctx.stroke();
            if (name === "volumeMuted") {
                line(ctx, 15, 9.5, 20, 14.5);
                line(ctx, 20, 9.5, 15, 14.5);
            } else {
                ctx.beginPath();
                ctx.arc(12, 12, 4.2, -Math.PI * 0.33, Math.PI * 0.33);
                ctx.stroke();
                ctx.beginPath();
                ctx.arc(12, 12, 7.5, -Math.PI * 0.32, Math.PI * 0.32);
                ctx.stroke();
            }
            break;

        case "brightness":
        case "sun":
            circle(ctx, 12, 12, 4);
            for (let i = 0; i < 8; i++) {
                const a = i * Math.PI / 4;
                line(ctx,
                     12 + Math.cos(a) * 6.3, 12 + Math.sin(a) * 6.3,
                     12 + Math.cos(a) * 9.2, 12 + Math.sin(a) * 9.2);
            }
            break;

        case "bell":
        case "bellOff":
            ctx.beginPath();
            ctx.moveTo(5.8, 16.5);
            ctx.quadraticCurveTo(7.4, 15.2, 7.4, 11.4);
            ctx.arc(12, 11.4, 4.6, Math.PI, 0, false);
            ctx.quadraticCurveTo(16.6, 15.2, 18.2, 16.5);
            ctx.closePath();
            ctx.stroke();
            ctx.beginPath();
            ctx.arc(12, 18.9, 1.2, 0, Math.PI);
            ctx.stroke();
            if (name === "bellOff")
                line(ctx, 4.5, 4.5, 19.5, 19.5);
            break;

        case "sliders":
            line(ctx, 4, 7, 20, 7);
            line(ctx, 4, 12, 20, 12);
            line(ctx, 4, 17, 20, 17);
            circle(ctx, 15.2, 7, 2.2, true);
            circle(ctx, 8.8, 12, 2.2, true);
            circle(ctx, 15.8, 17, 2.2, true);
            break;

        case "play":
            // Soft macOS-like filled triangle: wider 0.9 aspect (SF play.fill
            // proportion), shared 13-unit cap height (8.7 px) and generous
            // rounded corners at every vertex; optical centroid near cell center.
            roundedPoly(ctx, [8.3, 5.5, 20.0, 12.0, 8.3, 18.5], 1.4);
            ctx.fill();
            break;

        case "pause":
            // Two solid rounded bars close together (bar width ~29 % of cap
            // height, gap ~18 %), matching SF pause.fill proportions.
            roundRect(ctx, 7.15, 5.5, 3.7, 13.0, 1.7);
            ctx.fill();
            roundRect(ctx, 13.15, 5.5, 3.7, 13.0, 1.7);
            ctx.fill();
            break;

        case "previous":
            // Mirror pair with next (x' = 24 - x): rounded bar + rounded
            // triangle; 9.8 px optical width keeps an ~8 px visible gap to
            // the pause button and a soft, joined silhouette.
            roundedPoly(ctx, [19.35, 5.5, 8.75, 12.0, 19.35, 18.5], 2.0);
            ctx.fill();
            roundRect(ctx, 4.65, 5.5, 3.7, 13.0, 1.6);
            ctx.fill();
            break;

        case "next":
            roundedPoly(ctx, [4.65, 5.5, 15.25, 12.0, 4.65, 18.5], 2.0);
            ctx.fill();
            roundRect(ctx, 15.65, 5.5, 3.7, 13.0, 1.6);
            ctx.fill();
            break;

        case "cpu":
            roundRect(ctx, 6, 6, 12, 12, 2.2);
            ctx.stroke();
            roundRect(ctx, 9.2, 9.2, 5.6, 5.6, 1.2);
            ctx.stroke();
            for (let i = 0; i < 3; i++) {
                const p = 8.5 + i * 3.5;
                line(ctx, p, 2.8, p, 5.2);
                line(ctx, p, 18.8, p, 21.2);
                line(ctx, 2.8, p, 5.2, p);
                line(ctx, 18.8, p, 21.2, p);
            }
            break;

        case "ram":
            roundRect(ctx, 3, 7, 18, 9.5, 2);
            ctx.stroke();
            roundRect(ctx, 6, 10, 5, 3.5, 0.8);
            ctx.stroke();
            roundRect(ctx, 13, 10, 5, 3.5, 0.8);
            ctx.stroke();
            line(ctx, 7.5, 16.5, 7.5, 19);
            line(ctx, 12, 16.5, 12, 19);
            line(ctx, 16.5, 16.5, 16.5, 19);
            break;

        case "thermometer":
            ctx.beginPath();
            ctx.moveTo(9.6, 4.5);
            ctx.quadraticCurveTo(9.6, 3, 12, 3);
            ctx.quadraticCurveTo(14.4, 3, 14.4, 4.5);
            ctx.lineTo(14.4, 14.4);
            ctx.stroke();
            line(ctx, 9.6, 6, 9.6, 14.4);
            circle(ctx, 12, 18.2, 3.4);
            circle(ctx, 12, 18.2, 1.5, true);
            break;

        case "music":
            circle(ctx, 7, 18, 2.6);
            circle(ctx, 17, 16, 2.6);
            line(ctx, 9.6, 18, 9.6, 7);
            line(ctx, 19.6, 16, 19.6, 5);
            line(ctx, 9.6, 7, 19.6, 5);
            break;

        case "cloudSun":
            circle(ctx, 16.5, 8, 3.2);
            line(ctx, 21.5, 4.5, 23, 3);
            line(ctx, 12, 4.5, 13.5, 3);
            line(ctx, 21, 11, 23, 11);
            ctx.beginPath();
            ctx.moveTo(4, 17.5);
            ctx.quadraticCurveTo(4, 13.5, 8, 13.5);
            ctx.quadraticCurveTo(9.2, 9.5, 13.5, 10.3);
            ctx.quadraticCurveTo(17.5, 10.9, 17.5, 14.5);
            ctx.quadraticCurveTo(21, 14.7, 21, 17.2);
            ctx.quadraticCurveTo(21, 19.5, 18, 19.5);
            ctx.lineTo(7, 19.5);
            ctx.quadraticCurveTo(4, 19.5, 4, 17.5);
            ctx.stroke();
            break;

        case "cloud":
            ctx.beginPath();
            ctx.moveTo(4, 16.5);
            ctx.quadraticCurveTo(4, 12.2, 8.4, 12.2);
            ctx.quadraticCurveTo(9.8, 7.8, 14.2, 8.8);
            ctx.quadraticCurveTo(18.4, 9.6, 18.4, 13.2);
            ctx.quadraticCurveTo(21.5, 13.5, 21.5, 16.2);
            ctx.quadraticCurveTo(21.5, 18.7, 18.5, 18.7);
            ctx.lineTo(7, 18.7);
            ctx.quadraticCurveTo(4, 18.7, 4, 16.5);
            ctx.stroke();
            break;

        case "rain":
            ctx.beginPath();
            ctx.moveTo(4, 14.5);
            ctx.quadraticCurveTo(4, 10.5, 8.4, 10.5);
            ctx.quadraticCurveTo(9.8, 6.5, 14.2, 7.3);
            ctx.quadraticCurveTo(18.4, 8, 18.4, 11.5);
            ctx.quadraticCurveTo(21.5, 11.8, 21.5, 14.3);
            ctx.quadraticCurveTo(21.5, 16.5, 18.5, 16.5);
            ctx.lineTo(7, 16.5);
            ctx.quadraticCurveTo(4, 16.5, 4, 14.5);
            ctx.stroke();
            line(ctx, 8, 18.2, 7, 21);
            line(ctx, 12, 18.2, 11, 21);
            line(ctx, 16, 18.2, 15, 21);
            break;

        case "snow":
            ctx.beginPath();
            ctx.moveTo(4, 13.5);
            ctx.quadraticCurveTo(4, 9.5, 8.4, 9.5);
            ctx.quadraticCurveTo(9.8, 5.5, 14.2, 6.3);
            ctx.quadraticCurveTo(18.4, 7, 18.4, 10.5);
            ctx.quadraticCurveTo(21.5, 10.8, 21.5, 13.3);
            ctx.quadraticCurveTo(21.5, 15.5, 18.5, 15.5);
            ctx.lineTo(7, 15.5);
            ctx.quadraticCurveTo(4, 15.5, 4, 13.5);
            ctx.stroke();
            line(ctx, 8, 18.5, 8, 20.5);
            line(ctx, 7, 19.5, 9, 19.5);
            line(ctx, 12, 18.5, 12, 20.5);
            line(ctx, 11, 19.5, 13, 19.5);
            line(ctx, 16, 18.5, 16, 20.5);
            line(ctx, 15, 19.5, 17, 19.5);
            break;

        case "fog":
            ctx.beginPath();
            ctx.moveTo(4, 12.5);
            ctx.quadraticCurveTo(4, 8.5, 8.4, 8.5);
            ctx.quadraticCurveTo(9.8, 4.5, 14.2, 5.3);
            ctx.quadraticCurveTo(18.4, 6, 18.4, 9.5);
            ctx.quadraticCurveTo(21.5, 9.8, 21.5, 12.3);
            ctx.quadraticCurveTo(21.5, 14.5, 18.5, 14.5);
            ctx.lineTo(7, 14.5);
            ctx.quadraticCurveTo(4, 14.5, 4, 12.5);
            ctx.stroke();
            line(ctx, 5, 17.5, 19, 17.5);
            line(ctx, 7, 20.5, 21, 20.5);
            break;

        case "thunder":
            ctx.beginPath();
            ctx.moveTo(4, 13.5);
            ctx.quadraticCurveTo(4, 9.5, 8.4, 9.5);
            ctx.quadraticCurveTo(9.8, 5.5, 14.2, 6.3);
            ctx.quadraticCurveTo(18.4, 7, 18.4, 10.5);
            ctx.quadraticCurveTo(21.5, 10.8, 21.5, 13.3);
            ctx.quadraticCurveTo(21.5, 15.5, 18.5, 15.5);
            ctx.lineTo(7, 15.5);
            ctx.quadraticCurveTo(4, 15.5, 4, 13.5);
            ctx.stroke();
            poly(ctx, [13, 15.5, 9.5, 20, 12.2, 20, 11, 22.5, 15, 18.3, 12.3, 18.3], true, true);
            break;

        case "bolt":
            poly(ctx, [13.5, 2.5, 6.5, 13, 11.5, 13, 10.5, 21.5, 17.5, 10.5, 12.5, 10.5], true, true);
            break;

        case "chevronLeft":
            poly(ctx, [15, 5, 9, 12, 15, 19]);
            break;

        case "chevronRight":
            poly(ctx, [9, 5, 15, 12, 9, 19]);
            break;

        case "app":
            roundRect(ctx, 4, 4, 16, 16, 4);
            ctx.stroke();
            line(ctx, 4, 9, 20, 9);
            line(ctx, 9, 9, 9, 20);
            break;

        case "unavailable":
            circle(ctx, 12, 12, 8.5);
            line(ctx, 6, 6, 18, 18);
            break;

        default:
            circle(ctx, 12, 12, 8);
            break;
        }
    }
}
