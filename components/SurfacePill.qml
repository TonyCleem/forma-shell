import QtQuick
import qs.theme

// Shared capsule surface for functionally related controls.
// Content is centered horizontally and vertically; the capsule hugs it with
// the same padding everywhere.
Rectangle {
    id: root

    default property alias content: holder.data

    property real horizontalPadding: Metrics.groupPadding
    property real contentHeight: Metrics.islandHeight

    implicitWidth: holder.childrenRect.width + horizontalPadding * 2
    implicitHeight: contentHeight
    radius: height / 2
    color: Theme.surfaceVariant
    border.width: Metrics.borderWidth
    border.color: Theme.outline
    antialiasing: true

    Item {
        id: holder
        anchors.centerIn: parent
        width: childrenRect.width
        height: childrenRect.height
    }
}
