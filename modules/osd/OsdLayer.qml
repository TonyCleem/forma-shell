pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../themes"

PanelWindow {
    id: root

    required property ShellScreen output
    required property var osd

    readonly property string position: String(Theme.osd.position || "bottom-right")
    readonly property bool anchoredLeft: root.position.indexOf("left") >= 0
    readonly property bool anchoredTop: root.position.indexOf("top") >= 0

    visible: root.osd.layerVisible && root.osd.screenName === root.output.name
    screen: output
    anchors {
        top: true
        left: true
        right: true
        bottom: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "forma-osd"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {}

    OsdView {
        id: view
        osd: root.osd
        screenName: root.output.name
        x: root.anchoredLeft
            ? Theme.osd.offsetX
            : root.width - view.width - Theme.osd.offsetX
        y: root.anchoredTop
            ? Theme.osd.offsetY
            : root.height - view.height - Theme.osd.offsetY
        opacity: root.osd.opacity
        transform: Scale {
            origin.x: root.anchoredLeft ? 0 : view.width
            origin.y: root.anchoredTop ? 0 : view.height
            xScale: Theme.osd.scale
            yScale: Theme.osd.scale
        }
    }
}
