import QtQuick
import QtQuick.Layouts
import "../themes"

Rectangle {
    id: root

    property bool active: false
    property bool interactive: true
    property string accessibleName: ""
    property string accessibleDescription: ""
    property real horizontalPadding: Theme.metrics.barButtonPadding
    property real minimumWidth: 0

    default property alias content: contentRow.data

    signal activated

    implicitWidth: Math.max(minimumWidth, contentRow.implicitWidth + horizontalPadding * 2)
    implicitHeight: Theme.metrics.barItemHeight
    radius: Theme.radii.barItem
    color: active ? Theme.colors.selected
        : interactive && pointer.containsMouse
            ? Qt.alpha(Theme.colors.hover, Theme.opacity.barItemHover)
            : "transparent"
    border.width: activeFocus ? 1 : 0
    border.color: Theme.colors.focus
    activeFocusOnTab: interactive

    Accessible.role: Accessible.Button
    Accessible.name: accessibleName
    Accessible.description: accessibleDescription
    Accessible.onPressAction: root.activated()

    RowLayout {
        id: contentRow
        anchors.centerIn: parent
        spacing: Theme.metrics.barButtonInnerGap
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        enabled: root.interactive
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activated()
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            root.activated()
            event.accepted = true
        }
    }
}
