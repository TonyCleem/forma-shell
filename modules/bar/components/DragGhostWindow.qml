import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.theme

// Small, click-through overlay that carries the drag ghost.
//
// Keeping the ghost on its own 160 x 40 layer surface lets it follow the
// pointer outside the 34 px bar without resizing or blurring a full-screen
// surface on every frame: the bar surface stays 34 px, the ghost surface only
// moves via layer-shell margins and never covers the output with a blur rule.
PanelWindow {
    id: root

    property var screenTarget: null
    property point targetPoint: Qt.point(0, 0)   // bar-window scene coordinates
    property bool workspaceDragging: false
    property bool windowDragging: false
    property var workspaceApps: []
    property string windowIconSource: ""
    property rect windowIconRect: Qt.rect(0, 0, 0, 0)
    property alias ghostContent: ghostContent
    property alias workspaceGhost: workspaceGhost
    property alias windowGhost: windowGhost

    readonly property int surfaceWidth: 160
    readonly property int surfaceHeight: 40
    readonly property int screenWidth: screenTarget ? screenTarget.width : 0
    readonly property int screenHeight: screenTarget ? screenTarget.height : 0
    readonly property int desiredLeft: Math.round(Metrics.screenMargin
                                                  + targetPoint.x
                                                  - surfaceWidth / 2)
    readonly property int desiredTop: Math.round(Metrics.screenMargin
                                                 + targetPoint.y
                                                 - surfaceHeight / 2)

    visible: workspaceDragging || windowDragging
    screen: screenTarget
    color: "transparent"
    implicitWidth: surfaceWidth
    implicitHeight: surfaceHeight
    // Overlay must not be pushed down by the bar's own reserved zone (40 px).
    exclusionMode: ExclusionMode.Ignore

    anchors {
        top: true
        left: true
    }

    margins {
        left: Math.max(0, Math.min(Math.max(0, screenWidth - surfaceWidth),
                                  desiredLeft))
        top: Math.max(0, Math.min(Math.max(0, screenHeight - surfaceHeight),
                                  desiredTop))
    }

    // Empty input region: pointer events pass through to the bar / windows
    // underneath while the ghost is under the cursor.
    mask: Region {
        width: 0
        height: 0
    }

    WlrLayershell.namespace: "forma-drag"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Item {
        id: ghostContent
        anchors.fill: parent

        WorkspaceCapsule {
            id: workspaceGhost
            anchors.centerIn: parent
            visible: root.workspaceDragging
            apps: root.workspaceApps
            ghost: true
        }

        WindowDragGhost {
            id: windowGhost
            anchors.centerIn: parent
            visible: root.windowDragging
            iconSource: root.windowIconSource
            iconRect: root.windowIconRect
        }
    }
}
