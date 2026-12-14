import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.theme
import qs.config
import qs.modules.bar.widgets
import qs.modules.bar.components

// One bar instance per screen.
// The bar has no shared surface: every group is an independent island.
// Left/right sections are anchored; the center group computes its own
// adaptive anchor from their actual geometry (see CenterGroup.qml).
PanelWindow {
    id: bar

    // Populated by Quickshell.Variants for each screen.
    property var modelData
    screen: modelData

    anchors {
        top: true
        left: true
        right: true
    }

    margins {
        top: Metrics.screenMargin
        left: Metrics.screenMargin
        right: Metrics.screenMargin
    }

    readonly property bool workspaceDragging: centerGroup.ambient.workspaceDragActive
    readonly property bool windowDragging: centerGroup.ambient.windowDragActive
    readonly property bool dragActive: workspaceDragging || windowDragging
    property alias centerGroup: centerGroup
    property alias barContent: content
    property alias ghostWindow: ghostWindow

    // The bar surface stays 34 px for its whole lifetime. The drag ghost lives
    // on a small click-through overlay (DragGhostWindow) so moving it never
    // forces a full-screen layer buffer redraw or blur on every frame.
    implicitHeight: Metrics.islandHeight + Metrics.panelBottomGap
    exclusiveZone: Metrics.screenMargin + Metrics.islandHeight + Metrics.panelBottomGap
    color: "transparent"

    WlrLayershell.namespace: "forma-bar"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    readonly property int innerWidth: width - Metrics.panelPadding * 2
    readonly property bool compact: innerWidth < Metrics.compactBarWidth
    readonly property bool narrow: innerWidth < Metrics.narrowBarWidth
    readonly property bool tiny: innerWidth < Metrics.tinyBarWidth
    Item {
        id: content
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: Metrics.islandHeight + Metrics.panelBottomGap

        Row {
            id: leftSection
            anchors.left: parent.left
            anchors.leftMargin: Metrics.panelPadding
            anchors.verticalCenter: parent.verticalCenter
            width: implicitWidth
            height: Metrics.islandHeight
            spacing: Metrics.itemGap

            TimeWeather {
                barWindow: bar
                compact: bar.compact
            }

            Telemetry {
                visible: !bar.compact
                barWindow: bar
            }
        }

        Row {
            id: rightSection
            anchors.right: parent.right
            anchors.rightMargin: Metrics.panelPadding
            anchors.verticalCenter: parent.verticalCenter
            width: implicitWidth
            height: Metrics.islandHeight
            spacing: Metrics.itemGap

            MediaPlayer {
                barWindow: bar
                compact: bar.tiny
            }

            SystemTray {
                barWindow: bar
                showBluetooth: !bar.tiny
                showBrightness: !bar.tiny
            }

            Notifications {
                barWindow: bar
            }

            ControlCenter {
                barWindow: bar
            }
        }

        CenterGroup {
            id: centerGroup
            anchors.verticalCenter: parent.verticalCenter
            leftSection: leftSection
            rightSection: rightSection
            screen: bar.screen
            barWindow: bar
        }
    }

    DragGhostWindow {
        id: ghostWindow

        screenTarget: bar.screen
        targetPoint: bar.workspaceDragging
                     ? centerGroup.ambient.workspaceDragPoint
                     : centerGroup.ambient.windowDragPoint
        workspaceDragging: bar.workspaceDragging
        windowDragging: bar.windowDragging
        workspaceApps: centerGroup.ambient.workspaceDragApps
        windowIconSource: centerGroup.ambient.windowDragIconSource
        windowIconRect: centerGroup.ambient.windowDragIconRect
    }
}
