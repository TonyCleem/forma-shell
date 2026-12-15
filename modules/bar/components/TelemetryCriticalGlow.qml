import QtQuick
import qs.theme
import qs.components

// Soft red breathing halo for a telemetry metric at a critical value.
//
// Uses the same radial falloff as the workspace activity glow, scaled to the
// 22 px gauge ring and kept inside the 32 px capsule contour. The blink is a
// slow cosine breath (2.8 s cycle) with a low peak opacity so it reads as a
// quiet alert. With reduced motion the halo stays steady and does not
// oscillate.
Item {
    id: root

    property bool active: false
    // Shared breathing phase from Telemetry.qml so simultaneously critical
    // metrics pulse in sync; 0..1 linear, cosine makes the loop continuous.
    property real phase: 0
    property real presence: 0

    readonly property real breath: Motion.reduceMotion
                                   ? 1
                                   : 0.5 * (1 - Math.cos(phase * Math.PI * 2))
    readonly property real level: presence * breath

    implicitWidth: Metrics.telemetryCriticalGlowSize
    implicitHeight: implicitWidth
    width: implicitWidth
    height: implicitHeight
    visible: level > 0.001

    SoftHalo {
        anchors.fill: parent
        color: Theme.error
        innerRadius: Metrics.gaugeVisibleRadius
        outerRadius: Metrics.telemetryCriticalGlowRadius
        alpha: Theme.opacityTelemetryCritical * root.level
        hollow: true
    }

    NumberAnimation {
        id: presenceAnimation
        target: root
        property: "presence"
        duration: Motion.telemetryCriticalFade
        easing.type: Easing.OutCubic
    }

    function syncPresence() {
        const target = active ? 1 : 0;
        if (Motion.reduceMotion) {
            presenceAnimation.stop();
            presence = target;
            return;
        }
        if (presence === target && !presenceAnimation.running)
            return;
        presenceAnimation.stop();
        presenceAnimation.from = presence;
        presenceAnimation.to = target;
        presenceAnimation.restart();
    }

    onActiveChanged: syncPresence()
    Component.onCompleted: syncPresence()
}
