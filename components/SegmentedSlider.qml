import QtQuick
import "../themes"

Item {
    id: root

    property real value: 0
    property real from: 0
    property real to: 100
    property real stepSize: 1
    property int segments: Theme.metrics.segmentedVolumeSegments
    property real wheelStep: 5
    property string screenName: ""
    property alias dragging: bar.dragging
    property alias internalValue: bar.liveValue

    signal moved(real value)

    implicitHeight: Theme.metrics.segmentedControlHeight
    activeFocusOnTab: true
    opacity: enabled ? 1 : Theme.opacity.disabled

    function clampValue(input: real): real {
        return bar.clampValue(input)
    }

    function quantize(input: real): real {
        return bar.quantize(input)
    }

    function valueAtX(position: real): real {
        return bar.valueAtX(position)
    }

    function setValue(nextValue: real): void {
        bar.setValue(nextValue)
    }

    function stepBy(delta: real): void {
        bar.stepBy(delta)
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: -2
        visible: root.activeFocus
        color: "transparent"
        border.width: 1
        border.color: Theme.colors.focus
        radius: 2
    }

    SegmentedBar {
        id: bar
        anchors.fill: parent
        interactive: true
        focusTarget: root
        enabled: root.enabled
        from: root.from
        to: root.to
        value: root.value
        stepSize: root.stepSize
        wheelStep: root.wheelStep
        segments: root.segments
        screenName: root.screenName
        filledColor: root.enabled ? Theme.colors.accent : Theme.colors.inkFaint
        emptyColor: Theme.colors.borderStrong
        onMoved: value => root.moved(value)
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Left || event.key === Qt.Key_Down) {
            root.stepBy(-root.stepSize)
            event.accepted = true
        } else if (event.key === Qt.Key_Right || event.key === Qt.Key_Up) {
            root.stepBy(root.stepSize)
            event.accepted = true
        } else if (event.key === Qt.Key_PageDown) {
            root.stepBy(-root.stepSize * 5)
            event.accepted = true
        } else if (event.key === Qt.Key_PageUp) {
            root.stepBy(root.stepSize * 5)
            event.accepted = true
        } else if (event.key === Qt.Key_Home) {
            root.stepBy(root.from - root.internalValue)
            event.accepted = true
        } else if (event.key === Qt.Key_End) {
            root.stepBy(root.to - root.internalValue)
            event.accepted = true
        }
    }
}
