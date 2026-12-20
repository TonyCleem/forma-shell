import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../themes"

PanelWindow {
    id: root

    required property ShellScreen output
    property url imageSource

    screen: output
    anchors {
        left: true
        right: true
        top: true
        bottom: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: Theme.colors.canvas
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "forma-wallpaper"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {}

    Image {
        anchors.fill: parent
        source: root.imageSource
        asynchronous: true
        fillMode: Image.PreserveAspectCrop
        clip: true
        cache: true
    }
}
