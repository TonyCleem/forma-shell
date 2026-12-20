import QtQuick
import "../themes"

Rectangle {
    id: root

    property string text: ""
    property bool primary: false
    property bool compact: false
    property string label: text

    signal clicked

    implicitWidth: labelText.implicitWidth + (compact ? Theme.spacing.md : Theme.spacing.lg)
    implicitHeight: compact ? 24 : 28
    radius: Theme.radii.control
    color: !enabled ? Theme.colors.surfaceRaised
        : mouse.pressed ? (primary ? Theme.colors.inkMuted : Theme.colors.pressed)
        : mouse.containsMouse ? (primary ? Theme.colors.accent : Theme.colors.hover)
        : primary ? Theme.colors.accent
        : "transparent"
    border.width: primary && enabled ? 0 : 1
    border.color: Theme.colors.border
    opacity: enabled ? 1 : 0.7

    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.onPressAction: root.clicked()

    Rectangle {
        visible: root.activeFocus
        anchors.fill: parent
        anchors.margins: -2
        radius: Theme.radii.control + 2
        color: "transparent"
        border.width: 1
        border.color: Theme.colors.focus
    }

    Text {
        id: labelText
        anchors.centerIn: parent
        text: root.text
        color: !root.enabled ? Theme.colors.inkMuted
            : root.primary ? Theme.colors.accentInk : Theme.colors.ink
        font.family: Theme.typography.sans
        font.pixelSize: Theme.typography.captionSize
        font.weight: Theme.typography.weightMedium
        elide: Text.ElideRight
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            root.clicked()
            event.accepted = true
        }
    }
}
