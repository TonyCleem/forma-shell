import QtQuick
import qs.theme
import qs.components

// Preview capsule for the applications of a workspace.
//
// One 22 px cell and an 18 px app icon per application, 5 px gaps, 2 px
// insets. The ghost variant is used while a workspace is dragged; the number
// and the window count are intentionally not displayed.
Item {
    id: root

    property var apps: []
    property bool ghost: false

    readonly property int maxApps: Metrics.workspaceCapsuleMaxApps
    readonly property var shownApps: (apps || []).slice(0, maxApps)
    readonly property int appCount: shownApps.length
    readonly property real contentWidth: appCount > 0
        ? appCount * Metrics.ambientWindowCell
          + (appCount - 1) * Metrics.ambientWindowGap
        : 0

    implicitWidth: appCount > 0
        ? 2 * (Metrics.ambientNestedPadding + Metrics.borderWidth) + contentWidth
        : Metrics.capsuleHeight
    implicitHeight: Metrics.capsuleHeight
    width: implicitWidth
    height: implicitHeight
    opacity: ghost ? Theme.opacityDragGhost : 1

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Theme.surfaceHover
        border.width: Metrics.borderWidth
        border.color: Theme.outline
        antialiasing: true
    }

    Row {
        id: appRow

        x: Metrics.ambientNestedPadding + Metrics.borderWidth
        anchors.verticalCenter: parent.verticalCenter
        spacing: Metrics.ambientWindowGap

        Repeater {
            model: root.shownApps

            delegate: IconButton {
                required property var modelData

                width: Metrics.ambientWindowCell
                height: Metrics.ambientWindowCell
                icon: "app"
                iconSource: modelData.iconSource || ""
                sourceRect: modelData.iconRect || Qt.rect(0, 0, 0, 0)
                iconSize: Metrics.ambientWindowIcon
                iconColor: Theme.iconDefault
                backgroundRadius: width / 2
                enabled: false
            }
        }
    }

    Rectangle {
        visible: root.appCount === 0
        anchors.centerIn: parent
        width: Metrics.workspaceCapsuleEmptyDot
        height: width
        radius: width / 2
        color: Theme.withAlpha(Theme.foreground, Theme.opacitySubtle)
        antialiasing: true
    }
}
