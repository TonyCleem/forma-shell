import QtQuick
import qs.theme
import qs.components

// Soft lamp-like activity halo around a non-active workspace dot.
//
// The luminous band grows from the dot edge outward to ambientHaloSize
// (16 px, the same outer circle as the active Pure Halo) while the glow is
// bright, then narrows back into the dot and fades. There is no hard stroke:
// the light falls off through a radial gradient.
Item {
    id: root

    property real level: 0
    property color glowColor: Theme.activity
    readonly property real grow: Math.max(0, Math.min(1, root.level))

    implicitWidth: Metrics.workspaceActivityGlowSize
    implicitHeight: implicitWidth
    width: implicitWidth
    height: implicitHeight
    visible: level > 0.001

    SoftHalo {
        anchors.fill: parent
        color: root.glowColor
        innerRadius: Metrics.dotSize / 2
        outerRadius: Metrics.dotSize / 2
                     + Metrics.workspaceActivityGlowThickness * root.grow
        alpha: Theme.opacityWorkspaceActivity * root.grow
    }
}
