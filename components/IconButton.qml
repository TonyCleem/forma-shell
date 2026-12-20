import QtQuick
import "../themes"

Rectangle {
    id: root

    property string icon: ""
    property string label: ""
    property bool active: false
    property bool barItem: false
    property bool wheelEnabled: false
    property real iconSize: Theme.metrics.controlIconSize
    property color restColor: Theme.colors.inkMuted
    property color activeColor: Theme.colors.ink

    signal clicked
    signal secondaryClicked
    signal wheeled(var wheel)

    implicitWidth: Theme.metrics.controlSize
    implicitHeight: barItem ? Theme.metrics.barItemHeight : Theme.metrics.controlSize
    radius: barItem ? Theme.radii.barItem : Theme.radii.control
    color: !enabled ? "transparent"
        : mouse.pressed ? Theme.colors.pressed
        : active ? Theme.colors.selected
        : mouse.containsMouse
            ? (barItem ? Qt.alpha(Theme.colors.hover, Theme.opacity.barItemHover) : Theme.colors.hover)
            : "transparent"
    border.width: activeFocus ? 1 : 0
    border.color: Theme.colors.focus
    opacity: enabled ? 1 : Theme.opacity.disabled

    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.focusable: activeFocusOnTab
    Accessible.onPressAction: root.clicked()

    Icon {
        anchors.centerIn: parent
        name: root.icon
        size: root.iconSize
        color: mouse.containsMouse || root.active || root.activeFocus ? root.activeColor : root.restColor
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: event => {
            if (event.button === Qt.RightButton) root.secondaryClicked()
            else root.clicked()
        }
        onWheel: wheel => {
            if (!root.enabled || !root.wheelEnabled) return
            root.wheeled(wheel)
        }
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            root.clicked()
            event.accepted = true
        }
    }
}
