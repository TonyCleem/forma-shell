pragma ComponentBehavior: Bound

import QtQuick
import "../../themes"
import "../../core/WheelScroll.js" as WheelScroll

Item {
    id: root

    property var workspaces: []
    property string activeWorkspaceId: ""
    property string pendingWorkspaceId: ""
    property var wheelState: WheelScroll.createState()

    signal selected(var workspace)

    function workspaceIndexById(id: string): int {
        if (!id || !root.workspaces) return -1
        for (let index = 0; index < root.workspaces.length; ++index) {
            const workspace = root.workspaces[index]
            if (workspace && String(workspace.id) === id) return index
        }
        return -1
    }

    function findActiveIndex(): int {
        if (root.pendingWorkspaceId.length > 0) {
            const pendingIndex = root.workspaceIndexById(root.pendingWorkspaceId)
            if (pendingIndex >= 0) return pendingIndex
        }
        if (root.activeWorkspaceId.length > 0) {
            const activeIndex = root.workspaceIndexById(root.activeWorkspaceId)
            if (activeIndex >= 0) return activeIndex
        }
        if (!root.workspaces) return -1
        for (let index = 0; index < root.workspaces.length; ++index) {
            const workspace = root.workspaces[index]
            if (workspace && workspace.active === true) return index
        }
        return -1
    }

    function chooseWorkspace(workspace): void {
        if (!workspace) return
        const id = String(workspace.id ?? "")
        root.pendingWorkspaceId = id
        if (id.length > 0) pendingTimer.restart()
        else pendingTimer.stop()
        root.selected(workspace)
    }

    function cycleWorkspace(offset: int): void {
        const count = root.workspaces ? root.workspaces.length : 0
        if (count <= 1) return
        let activeIndex = root.findActiveIndex()
        if (activeIndex < 0) activeIndex = 0
        const targetIndex = ((activeIndex + offset) % count + count) % count
        if (targetIndex === activeIndex) return
        const target = root.workspaces[targetIndex]
        if (target) root.chooseWorkspace(target)
    }

    function handleWheel(wheel): void {
        if (!root.workspaces || root.workspaces.length === 0) return
        const steps = WheelScroll.consumeStep(wheel, root.wheelState,
            WheelScroll.WORKSPACE_STEP_PIXELS, 0, true)
        if (steps !== 0) root.cycleWorkspace(steps > 0 ? -1 : 1)
        wheel.accepted = true
    }

    onActiveWorkspaceIdChanged: {
        if (root.pendingWorkspaceId.length > 0
            && String(root.activeWorkspaceId) === root.pendingWorkspaceId) {
            root.pendingWorkspaceId = ""
            pendingTimer.stop()
        }
    }

    Timer {
        id: pendingTimer
        interval: 450
        repeat: false
        onTriggered: root.pendingWorkspaceId = ""
    }

    implicitWidth: row.implicitWidth
    implicitHeight: Theme.metrics.barItemHeight

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: wheel => root.handleWheel(wheel)
    }

    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.metrics.workspaceGap

        Repeater {
            model: root.workspaces

            Rectangle {
                id: item
                required property var modelData
                readonly property bool isActive: modelData.active === true || modelData.id === root.activeWorkspaceId
                readonly property bool hovered: pointer.containsMouse
                readonly property string labelText: {
                    const name = String(modelData.name ?? "")
                    const index = String(modelData.index ?? "")
                    if (name.length > 0 && !/^\d+$/.test(name)) return name
                    const number = /^\d+$/.test(name) ? name : index
                    return number.length > 0 ? number.padStart(2, "0") : "?"
                }

                width: Math.max(Theme.metrics.workspaceWidth,
                    label.implicitWidth + Theme.metrics.workspacePadding * 2)
                height: Theme.metrics.workspaceHeight
                radius: Theme.radii.barItem
                color: isActive ? Theme.colors.inverse
                    : hovered ? Qt.alpha(Theme.colors.hover, Theme.opacity.barItemHover)
                    : "transparent"
                border.width: activeFocus ? 1 : 0
                border.color: Theme.colors.focus
                activeFocusOnTab: true

                Accessible.role: Accessible.Button
                Accessible.name: "Рабочее пространство " + labelText
                Accessible.description: isActive ? "Активное" : ""
                Accessible.onPressAction: root.chooseWorkspace(item.modelData)

                Text {
                    id: label
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: 0.8
                    text: item.labelText
                    color: item.isActive ? Theme.colors.inverseInk : Theme.colors.inkMuted
                    font.family: Theme.typography.mono
                    font.pixelSize: Theme.typography.captionSize
                    font.weight: item.isActive ? Theme.typography.weightSemiBold : Theme.typography.weightMedium
                }

                MouseArea {
                    id: pointer
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.chooseWorkspace(item.modelData)
                    onWheel: wheel => root.handleWheel(wheel)
                }

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                        root.chooseWorkspace(item.modelData)
                        event.accepted = true
                    }
                }
            }
        }
    }
}
