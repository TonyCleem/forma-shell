import QtQuick
import qs.theme
import qs.components

// Floating ghost for a single running window. The workspace drag uses the
// horizontal WorkspaceCapsule instead; this one stays one app icon.
Item {
    id: root

    property string iconSource: ""
    property rect iconRect: Qt.rect(0, 0, 0, 0)

    implicitWidth: Metrics.capsuleHeight
    implicitHeight: Metrics.capsuleHeight
    width: implicitWidth
    height: implicitHeight
    opacity: Theme.opacityDragGhost

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Theme.surfacePressed
        border.width: Metrics.borderWidth
        border.color: Theme.outline
        antialiasing: true
    }

    IconButton {
        anchors.centerIn: parent
        width: Metrics.ambientWindowCell
        height: Metrics.ambientWindowCell
        icon: "app"
        iconSource: root.iconSource
        sourceRect: root.iconRect
        iconSize: Metrics.ambientWindowIcon
        iconColor: Theme.iconDefault
        enabled: false
    }
}
