pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "../../themes"
import "../../components"

Rectangle {
    id: root

    required property var osd
    required property string screenName

    readonly property string kind: root.osd.kind
    readonly property bool isVolume: root.kind === "volume"
    readonly property bool isBrightness: root.kind === "brightness"
    readonly property bool isBacklight: root.kind === "keyboardBacklight"
    readonly property bool isLayout: root.kind === "keyboardLayout"
    readonly property int metricPercent: root.isVolume
        ? root.osd.volumePercent : root.osd.brightnessPercent
    readonly property string metricIcon: root.isVolume
        ? root.osd.volumeIcon : root.osd.brightnessIcon
    readonly property int metricSegments: root.isVolume
        ? Theme.metrics.segmentedVolumeSegments
        : Theme.metrics.segmentedBrightnessSegments
    readonly property real resolvedWidth: {
        if (root.isVolume) return Theme.osd.volumeWidth
        if (root.isBrightness) return Theme.osd.brightnessWidth
        if (root.isBacklight) return Theme.osd.keyboardBacklightWidth
        if (root.isLayout) return Math.max(Theme.osd.keyboardLayoutWidth,
            layoutContent.implicitWidth + Theme.osd.paddingX * 2)
        return 0
    }

    visible: root.osd.layerVisible && root.kind.length > 0
    width: root.resolvedWidth
    height: Theme.osd.height
    radius: Theme.osd.radius
    color: Qt.alpha(Theme.colors.surface, Theme.osd.backgroundOpacity)
    border.width: 1
    border.color: Theme.colors.border
    antialiasing: root.radius > 0

    TextMetrics {
        id: percentMetrics
        font.family: Theme.typography.mono
        font.pixelSize: Theme.osd.fontSize
        font.weight: Theme.typography.weightMedium
        text: "100%"
    }

    RowLayout {
        id: metricRow
        visible: root.isVolume || root.isBrightness
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Theme.osd.paddingX
        anchors.rightMargin: Theme.osd.paddingX
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.osd.gap

        Icon {
            Layout.alignment: Qt.AlignVCenter
            name: root.metricIcon
            size: Theme.osd.iconSize
            color: Theme.colors.ink
        }

        SegmentedBar {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            from: 0
            to: 100
            value: root.metricPercent
            segments: root.metricSegments
            partialFill: true
            filledColor: Theme.colors.accent
            emptyColor: Theme.colors.borderStrong
            screenName: root.screenName
        }

        Text {
            Layout.alignment: Qt.AlignVCenter
            Layout.preferredWidth: Math.ceil(percentMetrics.advanceWidth)
            horizontalAlignment: Text.AlignRight
            text: root.metricPercent + "%"
            color: Theme.colors.ink
            font.family: Theme.typography.mono
            font.pixelSize: Theme.osd.fontSize
            font.weight: Theme.typography.weightMedium
        }
    }

    RowLayout {
        id: backlightRow
        visible: root.isBacklight
        anchors.centerIn: parent
        spacing: Theme.osd.gap

        KeyboardBacklightIcon {
            Layout.alignment: Qt.AlignVCenter
            backlightState: root.osd.backlightState
            size: Theme.osd.iconSize
            color: Theme.colors.ink
        }

        Text {
            Layout.alignment: Qt.AlignVCenter
            text: root.osd.backlightLabel
            color: Theme.colors.ink
            font.family: Theme.typography.mono
            font.pixelSize: Theme.osd.fontSize
            font.weight: Theme.typography.weightMedium
        }
    }

    Item {
        id: layoutContent
        visible: root.isLayout
        anchors.left: parent.left
        anchors.leftMargin: Theme.osd.paddingX
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: layoutCodeText.implicitWidth + Theme.osd.layoutGap
            + layoutNameText.implicitWidth
        implicitHeight: Math.max(layoutCodeText.implicitHeight,
            layoutNameText.implicitHeight)
        width: Math.max(0, root.width - Theme.osd.paddingX * 2)
        height: implicitHeight

        Text {
            id: layoutCodeText
            x: 0
            anchors.verticalCenter: parent.verticalCenter
            text: "[" + root.osd.layoutCode + "]"
            color: Theme.colors.ink
            font.family: Theme.typography.mono
            font.pixelSize: Theme.osd.fontSize
            font.weight: Theme.typography.weightMedium
        }

        Text {
            id: layoutNameText
            x: layoutCodeText.implicitWidth + Theme.osd.layoutGap
            width: Math.max(0, layoutContent.width - x)
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignHCenter
            text: root.osd.layoutName
            color: Theme.colors.inkMuted
            font.family: Theme.typography.sans
            font.pixelSize: Theme.osd.fontSize
            font.weight: Theme.typography.weightRegular
            wrapMode: Text.NoWrap
        }
    }
}
