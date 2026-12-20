pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../../themes"
import "../../components"

PanelWindow {
    id: root

    required property ShellScreen output
    required property var state
    required property var umbriel
    required property var network
    required property var bluetooth
    required property var audio
    required property var brightness
    required property var battery
    required property var weather
    required property var tray

    readonly property var outputWorkspaces: umbriel.workspacesFor(output.name)
    readonly property var activeWorkspace: umbriel.activeWorkspaceFor(output.name)
    readonly property var workspaceWindows: activeWorkspace
        ? umbriel.windowsForWorkspace(activeWorkspace.id) : []
    readonly property string activePopup: state.popupScreen === output.name ? state.popup : ""
    readonly property bool launcherHere: state.launcherOpen && state.launcherScreen === output.name
    readonly property real sideBudget: Math.max(0,
        root.width / 2 - centerWidgets.width / 2 - Theme.metrics.barMargin - Theme.spacing.lg * 2)
    readonly property real dividerSlotWidth: Theme.metrics.dividerThickness + Theme.metrics.barGap * 2
    readonly property real leftFixedWidth: launcherButton.width + Theme.metrics.barGap
        + workspacesWidget.implicitWidth + (divider.visible ? root.dividerSlotWidth : 0)
    readonly property real windowBudget: Math.max(0, Math.min(Theme.metrics.windowMaxWidth,
        root.sideBudget - root.leftFixedWidth))

    function anchorXFor(name: string): real {
        if (name === "calendar" || name === "weather") {
            const item = name === "calendar" ? dateWidget : weatherWidget
            const position = item.mapToItem(null, 0, 0)
            return position.x + item.width / 2
        }
        const anchor = rightGroup.anchorXFor(name)
        if (anchor >= 0) return anchor
        return root.width / 2
    }

    function syncPopupAnchor(): void {
        if (!root.state || !root.output) return
        const name = root.state.popup
        if (root.state.popupScreen !== root.output.name) return
        if (name !== "calendar" && name !== "weather" && name !== "tray"
            && name !== "battery" && name !== "volume") return
        const anchor = root.anchorXFor(name)
        if (anchor !== root.state.popupAnchorX) root.state.popupAnchorX = anchor
    }

    onWidthChanged: Qt.callLater(root.syncPopupAnchor)

    Connections {
        target: centerWidgets
        function onWidthChanged(): void { Qt.callLater(root.syncPopupAnchor) }
        function onXChanged(): void { Qt.callLater(root.syncPopupAnchor) }
    }

    Connections {
        target: rightGroup
        function onWidthChanged(): void { Qt.callLater(root.syncPopupAnchor) }
        function onXChanged(): void { Qt.callLater(root.syncPopupAnchor) }
    }

    Connections {
        target: root.state
        function onPopupChanged(): void { Qt.callLater(root.syncPopupAnchor) }
        function onPopupScreenChanged(): void { Qt.callLater(root.syncPopupAnchor) }
    }

    function layoutReport(): var {
        const leftPos = leftGroup.mapToItem(null, 0, 0)
        const centerPos = centerWidgets.mapToItem(null, 0, 0)
        const rightPos = rightGroup.mapToItem(null, 0, 0)
        const leftRight = leftPos.x + leftGroup.width
        const centerLeft = centerPos.x
        const centerRight = centerPos.x + centerWidgets.width
        const rightLeft = rightPos.x
        return {
            screen: output.name,
            width: root.width,
            height: root.height,
            barHeight: Theme.metrics.barHeight,
            centerX: centerPos.x + centerWidgets.width / 2,
            screenCenter: root.width / 2,
            leftRight: leftRight,
            centerLeft: centerLeft,
            centerRight: centerRight,
            rightLeft: rightLeft,
            rightEdge: rightPos.x + rightGroup.width,
            overlapLeft: leftRight > centerLeft,
            overlapRight: rightLeft < centerRight,
            workspaces: root.outputWorkspaces.length,
            windows: root.workspaceWindows.length,
            windowOrder: root.workspaceWindows.map(entry => ({
                id: entry.id,
                appId: entry.app_id,
                column: entry.column,
                row: entry.row,
                focused: entry.focused === true
            }))
        }
    }

    screen: output
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Theme.metrics.barHeight
    exclusiveZone: Theme.metrics.barHeight
    color: "transparent"
    WlrLayershell.namespace: "forma-bar"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {
        width: root.width
        height: Theme.metrics.barHeight
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Theme.colors.bar, Theme.opacity.bar)
    }

    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 1
        color: Theme.colors.border
    }

    RowLayout {
        id: leftGroup
        anchors.left: parent.left
        anchors.leftMargin: Theme.metrics.barMargin
        anchors.verticalCenter: parent.verticalCenter
        height: Theme.metrics.barHeight
        spacing: Theme.metrics.barGap

        BarButton {
            id: launcherButton
            Layout.alignment: Qt.AlignVCenter
            minimumWidth: Theme.metrics.logoAreaWidth
            horizontalPadding: (Theme.metrics.logoAreaWidth - Theme.metrics.logoSize) / 2
            active: root.launcherHere
            accessibleName: "Открыть лаунчер"
            accessibleDescription: "Логотип Forma"
            onActivated: root.state.toggleLauncher(root.output.name)

            FormaLogo {
                Layout.alignment: Qt.AlignVCenter
                size: Theme.metrics.logoSize
                color: Theme.colors.ink
            }
        }

        WorkspacesWidget {
            id: workspacesWidget
            Layout.alignment: Qt.AlignVCenter
            workspaces: root.outputWorkspaces
            activeWorkspaceId: root.activeWorkspace?.id ?? ""
            onSelected: workspace => root.umbriel.focusWorkspace(workspace)
        }

        Divider {
            id: divider
            Layout.alignment: Qt.AlignVCenter
            vertical: true
            visible: root.workspaceWindows.length > 0
        }

        RunningApps {
            Layout.alignment: Qt.AlignVCenter
            windows: root.workspaceWindows
            focusedWindowId: String(root.umbriel.focusedWindow?.id ?? "")
            maxWidth: root.windowBudget
            onWindowSelected: window => root.umbriel.focusWindow(window.id)
        }
    }

    RowLayout {
        id: centerWidgets
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        height: Theme.metrics.barHeight
        spacing: Theme.metrics.barGap

        DateWidget {
            id: dateWidget
            active: root.activePopup === "calendar"
            onActivated: root.state.togglePopup("calendar", root.output.name, root.anchorXFor("calendar"))
        }

        TimeWidget {
            id: timeWidget
            active: root.activePopup === "control"
            onActivated: root.state.togglePopup("control", root.output.name, -1)
        }

        WeatherWidget {
            id: weatherWidget
            weather: root.weather
            active: root.activePopup === "weather"
            onActivated: root.state.togglePopup("weather", root.output.name, root.anchorXFor("weather"))
        }
    }

    SystemStatus {
        id: rightGroup
        anchors.right: parent.right
        anchors.rightMargin: Theme.metrics.barMargin
        anchors.verticalCenter: parent.verticalCenter
        screenName: root.output.name
        activePopup: root.activePopup
        state: root.state
        umbriel: root.umbriel
        network: root.network
        bluetooth: root.bluetooth
        audio: root.audio
        brightness: root.brightness
        battery: root.battery
        tray: root.tray
    }
}
