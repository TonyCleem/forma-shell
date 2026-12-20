pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../themes"

PanelWindow {
    id: root

    required property ShellScreen output
    required property var service
    required property var screenshotService

    readonly property string position: String(Theme.notifications.position || "top-right")
    readonly property bool anchoredRight: root.position.indexOf("right") >= 0
    readonly property bool anchoredBottom: root.position.indexOf("bottom") >= 0
    readonly property bool replyActiveHere: root.service
        ? root.service.replyScreenName === root.output.name : false
    readonly property var entries: root.service
        ? root.service.entriesForScreen(root.output.name) : []

    visible: root.entries.length > 0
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
    WlrLayershell.namespace: "forma-notifications"
    WlrLayershell.keyboardFocus: root.replyActiveHere
        ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    mask: Region {
        id: maskRegion
        x: Math.floor(stack.x)
        y: Math.floor(stack.y)
        width: Math.ceil(stack.width)
        height: Math.ceil(stack.height)
    }

    NotificationStack {
        id: stack
        service: root.service
        screenshotService: root.screenshotService
        screenName: root.output.name
        alignRight: root.anchoredRight
        x: Math.round(root.anchoredRight
            ? root.width - stack.width - Theme.notifications.offsetX
            : Theme.notifications.offsetX)
        y: Math.round(root.anchoredBottom
            ? root.height - stack.height - Theme.notifications.offsetY
            : Theme.metrics.barHeight + Theme.notifications.offsetY)
    }

    Connections {
        target: stack
        function onXChanged(): void { maskRegion.changed() }
        function onYChanged(): void { maskRegion.changed() }
        function onWidthChanged(): void { maskRegion.changed() }
        function onHeightChanged(): void { maskRegion.changed() }
    }
}
