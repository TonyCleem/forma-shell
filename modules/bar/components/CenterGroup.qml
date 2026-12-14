import QtQuick
import qs.theme
import qs.modules.bar.widgets

// Adaptive center group: Ambient workspaces/windows capsule + launcher.
//
// The available area is derived from the actual left and right section
// geometry. The combined capsule is centered as one unit, but is clamped to the
// safe boundaries. Its max width is passed down so the active window capsule can
// reduce the number of visible windows before it could ever overflow the bar.
Item {
    id: root

    required property Item leftSection
    required property Item rightSection
    required property var screen
    property var barWindow: null
    property alias ambient: ambient

    readonly property real safeGap: Metrics.centerSafeGap
    readonly property real leftBoundary: leftSection
                                            ? leftSection.x + leftSection.width + safeGap
                                            : 0
    readonly property real rightBoundary: rightSection
                                             ? rightSection.x - safeGap
                                             : 0
    readonly property real availableWidth: Math.max(0, rightBoundary - leftBoundary)

    readonly property real searchWidth: search.implicitWidth
    readonly property real maxAmbientWidth: Math.max(0, availableWidth
                                                     - searchWidth
                                                     - Metrics.itemGap)
    readonly property real ambientWidth: ambient.width
    readonly property real groupWidth: ambientWidth > 0
                                       ? ambientWidth + Metrics.itemGap + searchWidth
                                       : searchWidth

    implicitHeight: Metrics.islandHeight
    width: groupWidth
    x: clamp(leftBoundary + Math.max(0, availableWidth - groupWidth) / 2,
             leftBoundary,
             rightBoundary - groupWidth)

    function clamp(value, low, high) {
        const upper = Math.max(low, high);
        return Math.min(Math.max(value, low), upper);
    }

    AmbientWorkspaces {
        id: ambient

        x: 0
        anchors.verticalCenter: parent.verticalCenter
        screen: root.screen
        maxWidth: root.maxAmbientWidth
    }

    Search {
        id: search

        x: root.ambientWidth + Metrics.itemGap
        anchors.verticalCenter: parent.verticalCenter
        barWindow: root.barWindow
    }
}
