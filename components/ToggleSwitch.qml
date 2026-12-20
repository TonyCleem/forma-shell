import QtQuick
import "../themes"

Rectangle {
    id: root

    property bool checked: false
    property bool interactive: true
    property string label: ""
    property real trackWidth: Theme.metrics.toggleWidth
    property real trackHeight: Theme.metrics.toggleHeight
    property real trackRadius: Theme.radii.toggleTrack
    property real knobSize: Theme.metrics.toggleKnobSize
    property real knobRadius: Theme.radii.toggleKnob
    property real knobInset: Theme.metrics.toggleKnobInset
    property color activeColor: Theme.colors.switchTrackOn
    property color inactiveColor: Theme.colors.switchTrackOff
    property color knobColor: Theme.colors.switchKnob

    signal toggled(bool value)

    implicitWidth: trackWidth
    implicitHeight: trackHeight
    radius: trackRadius
    color: checked ? activeColor : inactiveColor
    opacity: enabled ? 1 : Theme.opacity.disabled
    activeFocusOnTab: root.enabled

    Behavior on color {
        ColorAnimation { duration: Theme.motion.duration }
    }

    Accessible.role: Accessible.CheckBox
    Accessible.name: label
    Accessible.checkable: true
    Accessible.checked: checked
    Accessible.onPressAction: {
        if (root.enabled && root.interactive) root.toggled(!root.checked)
    }

    Rectangle {
        width: root.knobSize
        height: root.knobSize
        radius: root.knobRadius
        y: Math.round((root.height - height) / 2)
        x: root.checked
            ? root.width - width - root.knobInset
            : root.knobInset
        color: root.knobColor

        Behavior on x {
            NumberAnimation {
                duration: Theme.motion.duration
                easing.type: Easing.OutCubic
            }
        }
    }

    Rectangle {
        visible: root.activeFocus
        anchors.fill: parent
        anchors.margins: -3
        radius: root.trackRadius + 3
        color: "transparent"
        border.width: 1
        border.color: Theme.colors.focus
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.enabled && root.interactive
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled(!root.checked)
    }

    Keys.onPressed: event => {
        if (!root.enabled || !root.interactive) return
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            root.toggled(!root.checked)
            event.accepted = true
        }
    }
}
