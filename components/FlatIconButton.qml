import QtQuick
import "../themes"

Item {
    id: root

    property string icon: ""
    property string label: ""
    property color iconColor: Theme.colors.inkMuted
    property color hoverColor: Theme.colors.ink
    property bool active: false
    property real iconSize: Theme.metrics.controlIconSize
    property real buttonSize: Theme.metrics.soundMuteButtonSize
    property real buttonHeight: Theme.metrics.soundDropdownHeight

    signal clicked

    implicitWidth: root.buttonSize
    implicitHeight: root.buttonHeight
    activeFocusOnTab: enabled
    opacity: enabled ? 1 : Theme.opacity.disabled

    Rectangle {
        visible: root.activeFocus
        anchors.fill: parent
        anchors.margins: -2
        color: "transparent"
        border.width: 1
        border.color: Theme.colors.focus
        radius: 2
    }

    Icon {
        anchors.centerIn: parent
        name: root.icon
        size: root.iconSize
        color: root.active || pointer.containsMouse || root.activeFocus
            ? root.hoverColor : root.iconColor
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.enabled
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.clicked()
    }

    Accessible.role: Accessible.Button
    Accessible.name: root.label
    Accessible.onPressAction: {
        if (root.enabled) root.clicked()
    }

    Keys.onPressed: event => {
        if (!root.enabled) return
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter
            || event.key === Qt.Key_Space) {
            root.clicked()
            event.accepted = true
        }
    }
}
