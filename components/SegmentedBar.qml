pragma ComponentBehavior: Bound

import QtQuick
import "../themes"
import "../core/WheelScroll.js" as WheelScroll

Item {
    id: root

    property real value: 0
    property real from: 0
    property real to: 100
    property int segments: Theme.metrics.segmentedSegments
    readonly property real gap: Theme.metrics.segmentedGap
    readonly property real barHeight: Theme.metrics.segmentedBarHeight
    readonly property real segmentRadius: Theme.metrics.segmentedRadius
    property bool partialFill: false
    property color filledColor: Theme.colors.accent
    property color emptyColor: Theme.colors.borderStrong
    property string screenName: ""
    property real physicalScale: ScreenMetrics.scaleForScreen(root.screenName)

    property bool interactive: false
    property real stepSize: 1
    property real wheelStep: root.stepSize
    property var wheelState: WheelScroll.createState()
    property real interactionHeight: Theme.metrics.segmentedControlHeight
    property Item focusTarget: null
    property bool dragging: false
    property real liveValue: value

    readonly property real gridScale: root.physicalScale > 0 ? root.physicalScale : 1
    readonly property int segmentCount: Math.max(0, root.segments)
    readonly property int gapPixels: Math.max(1, Math.round(root.gap * root.gridScale))
    readonly property int heightPixels: Math.max(1, Math.round(root.barHeight * root.gridScale))
    readonly property int segmentPixels: {
        if (root.segmentCount <= 0) return 0
        const available = root.width * root.gridScale
        const gaps = Math.max(0, root.segmentCount - 1) * root.gapPixels
        return Math.max(0, Math.floor((available - gaps) / root.segmentCount))
    }
    readonly property real resolvedGap: root.gapPixels / root.gridScale
    readonly property real resolvedHeight: root.heightPixels / root.gridScale
    readonly property real segmentWidth: root.segmentPixels / root.gridScale
    readonly property real stride: root.segmentWidth + root.resolvedGap
    readonly property real usedWidth: root.segmentCount > 0
        ? root.segmentCount * root.segmentWidth
            + (root.segmentCount - 1) * root.resolvedGap
        : 0
    readonly property real contentOffsetX: Math.max(0, (root.width - root.usedWidth) / 2)
    readonly property real displayValue: root.interactive
        ? (root.enabled ? root.liveValue : root.from)
        : root.value
    readonly property real ratio: {
        const span = root.to - root.from
        if (!(span > 0)) return 0
        return Math.max(0, Math.min(1, (root.displayValue - root.from) / span))
    }
    readonly property real exactFilledCount: root.ratio * root.segmentCount
    readonly property int filledCount: Math.round(root.exactFilledCount)
    readonly property int fullSegments: Math.floor(root.exactFilledCount)
    readonly property real partialFraction: root.partialFill
        ? Math.max(0, Math.min(1, root.exactFilledCount - root.fullSegments))
        : 0
    readonly property real visualY: Math.max(0, (root.height - root.resolvedHeight) / 2)

    signal moved(real value)

    implicitHeight: root.interactive
        ? Math.max(root.resolvedHeight, root.interactionHeight)
        : root.resolvedHeight
    activeFocusOnTab: root.interactive && root.enabled && root.focusTarget === null

    function clampValue(input: real): real {
        return Math.max(root.from, Math.min(root.to, input))
    }

    function quantize(input: real): real {
        const steps = root.stepSize > 0
            ? Math.round((input - root.from) / root.stepSize) : 0
        return root.clampValue(root.from
            + steps * (root.stepSize > 0 ? root.stepSize : 1))
    }

    function valueAtX(position: real): real {
        const trackWidth = Math.max(1, root.usedWidth)
        const ratio = Math.max(0, Math.min(1,
            (position - root.contentOffsetX) / trackWidth))
        return root.quantize(root.from + ratio * (root.to - root.from))
    }

    function setValue(nextValue: real): void {
        const clamped = root.quantize(nextValue)
        if (clamped === root.liveValue) return
        root.liveValue = clamped
        root.moved(clamped)
    }

    function stepBy(delta: real): void {
        root.dragging = true
        root.setValue(root.liveValue + delta)
        root.dragging = false
    }

    function handleWheel(wheel): void {
        if (!root.interactive || !root.enabled) return
        const steps = WheelScroll.consumeStep(wheel, root.wheelState,
            WheelScroll.STEP_PIXELS, 0)
        if (steps !== 0) {
            root.dragging = true
            root.setValue(root.liveValue + steps * root.wheelStep)
            root.dragging = false
        }
        if (wheel) wheel.accepted = true
    }

    onValueChanged: {
        if (!root.dragging) root.liveValue = root.value
    }

    Component.onCompleted: root.liveValue = root.value

    Repeater {
        model: root.segmentCount

        Rectangle {
            id: segment
            required property int index

            readonly property real partialWidth: {
                if (!root.partialFill || segment.index !== root.fullSegments
                    || root.partialFraction <= 0) return 0
                const width = Math.round(root.segmentWidth * root.partialFraction
                    * root.gridScale) / root.gridScale
                return Math.min(root.segmentWidth,
                    Math.max(1 / root.gridScale, width))
            }

            x: root.contentOffsetX + segment.index * root.stride
            y: root.visualY
            width: root.segmentWidth
            height: root.resolvedHeight
            radius: root.segmentRadius
            color: root.partialFill
                ? (segment.index < root.fullSegments ? root.filledColor : root.emptyColor)
                : (segment.index < root.filledCount ? root.filledColor : root.emptyColor)
            antialiasing: root.segmentRadius > 0

            Rectangle {
                visible: root.partialFill && segment.index === root.fullSegments
                    && root.partialFraction > 0
                width: segment.partialWidth
                height: segment.height
                radius: root.segmentRadius
                color: root.filledColor
                antialiasing: root.segmentRadius > 0
            }
        }
    }

    Rectangle {
        visible: root.interactive && root.focusTarget === null && root.activeFocus
        anchors.fill: parent
        anchors.margins: -2
        color: "transparent"
        border.width: 1
        border.color: Theme.colors.focus
        radius: 2
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: root.interactive
        enabled: root.interactive && root.enabled
        cursorShape: root.interactive && root.enabled
            ? Qt.PointingHandCursor : Qt.ArrowCursor
        onPressed: mouse => {
            if (root.focusTarget !== null) root.focusTarget.forceActiveFocus()
            else root.forceActiveFocus()
            root.dragging = true
            root.liveValue = root.value
            root.setValue(root.valueAtX(mouse.x))
        }
        onPositionChanged: mouse => {
            if (pressed) root.setValue(root.valueAtX(mouse.x))
        }
        onReleased: root.dragging = false
        onCanceled: root.dragging = false
        onWheel: wheel => root.handleWheel(wheel)
    }

    Keys.onPressed: event => {
        if (!root.interactive || !root.enabled) return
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
            root.stepBy(root.from - root.liveValue)
            event.accepted = true
        } else if (event.key === Qt.Key_End) {
            root.stepBy(root.to - root.liveValue)
            event.accepted = true
        }
    }
}
