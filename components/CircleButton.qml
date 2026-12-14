import QtQuick
import qs.theme

// Round standalone bar button (search, notifications, control centre).
// The surface stays fixed; hover/press only alter its fill.
Rectangle {
    id: root

    default property alias content: holder.data

    property alias hovered: mouse.containsMouse
    property bool active: false
    signal clicked()
    signal secondaryClicked()

    implicitWidth: Metrics.circleButtonSize
    implicitHeight: Metrics.circleButtonSize
    radius: width / 2
    color: mouse.pressed
           ? Theme.surfacePressed
           : (mouse.containsMouse || root.active ? Theme.surfaceHover : Theme.surfaceVariant)
    border.width: Metrics.borderWidth
    border.color: Theme.outline
    antialiasing: true

    Behavior on color {
        ColorAnimation { duration: Theme.reduceMotion ? 0 : Motion.fast; easing.type: Motion.easeOut }
    }

    Item {
        id: holder
        anchors.centerIn: parent
        width: childrenRect.width
        height: childrenRect.height
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        enabled: root.enabled
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: function(mouse) {
            if (mouse.button === Qt.RightButton)
                root.secondaryClicked();
            else
                root.clicked();
        }
    }
}
