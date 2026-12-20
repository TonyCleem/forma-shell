pragma ComponentBehavior: Bound

import QtQuick
import "../../themes"
import "../../components"
import "../../core/WheelScroll.js" as WheelScroll

Item {
    id: root

    property var windows: []
    property string focusedWindowId: ""
    property string pendingWindowId: ""
    property real maxWidth: Theme.metrics.windowMaxWidth
    property var wheelState: WheelScroll.createState()

    signal windowSelected(var window)

    readonly property real contentWidth: row.implicitWidth
    readonly property real visibleWidth: Math.min(contentWidth, Math.max(0, maxWidth))
    readonly property real scrollOffset: flick.contentX
    readonly property string activeWindowId: root.pendingWindowId.length > 0
        ? root.pendingWindowId : root.focusedWindowId

    implicitWidth: visibleWidth
    implicitHeight: Theme.metrics.barItemHeight
    visible: windows.length > 0

    function windowIndexById(id: string): int {
        if (!id || !root.windows) return -1
        for (let index = 0; index < root.windows.length; ++index) {
            const window = root.windows[index]
            if (window && String(window.id) === id) return index
        }
        return -1
    }

    function findActiveIndex(): int {
        if (root.pendingWindowId.length > 0) {
            const pendingIndex = root.windowIndexById(root.pendingWindowId)
            if (pendingIndex >= 0) return pendingIndex
        }
        if (root.focusedWindowId.length > 0) {
            const focusedIndex = root.windowIndexById(root.focusedWindowId)
            if (focusedIndex >= 0) return focusedIndex
        }
        if (!root.windows) return -1
        for (let index = 0; index < root.windows.length; ++index) {
            const window = root.windows[index]
            if (window && window.focused === true) return index
        }
        return -1
    }

    function chooseWindow(window): void {
        if (!window) return
        const id = String(window.id ?? "")
        root.pendingWindowId = id
        if (id.length > 0) pendingTimer.restart()
        else pendingTimer.stop()
        root.windowSelected(window)
    }

    function cycleWindow(offset: int): void {
        const count = root.windows ? root.windows.length : 0
        if (count <= 1) return
        let activeIndex = root.findActiveIndex()
        if (activeIndex < 0) activeIndex = 0
        const targetIndex = ((activeIndex + offset) % count + count) % count
        if (targetIndex === activeIndex) return
        const target = root.windows[targetIndex]
        if (target) root.chooseWindow(target)
    }

    function handleWheel(wheel): void {
        if (!root.windows || root.windows.length === 0) return
        if (root.windows.length > 1) {
            const steps = WheelScroll.consumeStep(wheel, root.wheelState,
                WheelScroll.WINDOW_STEP_PIXELS, 0, true)
            if (steps !== 0) root.cycleWindow(steps > 0 ? -1 : 1)
        }
        if (wheel) wheel.accepted = true
    }

    function revealActive(): void {
        if (flick.width <= 0 || flick.contentWidth <= flick.width) return
        const index = root.windowIndexById(root.activeWindowId)
        if (index < 0) return
        const itemX = index * (Theme.metrics.appCellWidth + Theme.metrics.appCellGap)
        const itemRight = itemX + Theme.metrics.appCellWidth
        if (itemX < flick.contentX) flick.contentX = itemX
        else if (itemRight > flick.contentX + flick.width)
            flick.contentX = Math.max(0, Math.min(flick.contentWidth - flick.width, itemRight - flick.width))
    }

    onWindowsChanged: {
        if (root.pendingWindowId.length > 0
            && root.windowIndexById(root.pendingWindowId) < 0)
            root.pendingWindowId = ""
        Qt.callLater(revealActive)
    }
    onFocusedWindowIdChanged: {
        if (root.pendingWindowId.length > 0
            && String(root.focusedWindowId) === root.pendingWindowId) {
            root.pendingWindowId = ""
            pendingTimer.stop()
        }
        Qt.callLater(revealActive)
    }
    onActiveWindowIdChanged: Qt.callLater(revealActive)
    onWidthChanged: Qt.callLater(revealActive)
    Component.onCompleted: Qt.callLater(revealActive)

    Timer {
        id: pendingTimer
        interval: 450
        repeat: false
        onTriggered: root.pendingWindowId = ""
    }

    Flickable {
        id: flick
        anchors.verticalCenter: parent.verticalCenter
        width: root.visibleWidth
        height: Theme.metrics.barItemHeight
        contentWidth: row.implicitWidth
        contentHeight: height
        clip: true
        interactive: contentWidth > width
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds

        WheelHandler {
            onWheel: event => root.handleWheel(event)
        }

        Row {
            id: row
            spacing: Theme.metrics.appCellGap

            Repeater {
                model: root.windows

                Rectangle {
                    id: slot
                    required property var modelData
                    readonly property bool active: root.activeWindowId.length > 0
                        ? String(modelData.id) === root.activeWindowId
                        : modelData.focused === true
                    readonly property bool hovered: pointer.containsMouse

                    width: Theme.metrics.appCellWidth
                    height: Theme.metrics.barItemHeight
                    radius: Theme.radii.barItem
                    color: active ? Theme.colors.selected
                        : hovered ? Qt.alpha(Theme.colors.hover, Theme.opacity.barItemHover)
                        : "transparent"
                    border.width: active ? 1 : 0
                    border.color: Theme.colors.borderStrong
                    activeFocusOnTab: true

                    Accessible.role: Accessible.Button
                    Accessible.name: String(modelData.title || modelData.app_id || "Окно")
                    Accessible.description: active ? "Активное окно" : ""
                    Accessible.onPressAction: root.chooseWindow(slot.modelData)

                    AppIcon {
                        anchors.centerIn: parent
                        appId: String(slot.modelData.app_id || "")
                        size: Theme.metrics.iconSize
                    }

                    Rectangle {
                        visible: slot.active
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 14
                        height: 2
                        radius: 1
                        color: Theme.colors.ink
                    }

                    MouseArea {
                        id: pointer
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.chooseWindow(slot.modelData)
                        onWheel: wheel => root.handleWheel(wheel)
                    }

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                            root.chooseWindow(slot.modelData)
                            event.accepted = true
                        }
                    }
                }
            }
        }
    }
}
