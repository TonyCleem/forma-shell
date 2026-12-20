pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "../../themes"
import "../../components"

ColumnLayout {
    id: root

    required property var service

    signal closeRequested
    signal contextRequested(var item, point position)

    readonly property var items: service ? service.items : []

    spacing: 0

    function activateItem(item: var): void {
        if (!item) return
        if (root.service) root.service.activate(item)
        root.closeRequested()
    }

    function requestContext(item: var, cell: Item): void {
        if (!item) return
        const center = cell.mapToItem(null, cell.width / 2, cell.height / 2)
        root.contextRequested(item, center)
    }

    Text {
        Layout.fillWidth: true
        visible: root.items.length === 0
        Layout.preferredHeight: 52
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: "Нет значков в трее"
        color: Theme.colors.inkMuted
        font.family: Theme.typography.sans
        font.pixelSize: Theme.typography.labelSize
    }

    GridLayout {
        visible: root.items.length > 0
        Layout.alignment: Qt.AlignHCenter
        columns: Math.min(Theme.metrics.trayMaxColumns, Math.max(1, root.items.length))
        columnSpacing: Theme.spacing.xs
        rowSpacing: Theme.spacing.xs

        Repeater {
            model: root.items

            Rectangle {
                id: cell
                required property var modelData
                required property int index

                readonly property bool hovered: cellPointer.containsMouse

                Layout.preferredWidth: Theme.metrics.trayCellSize
                Layout.preferredHeight: Theme.metrics.trayCellSize
                radius: Theme.radii.barItem
                color: hovered
                    ? Qt.alpha(Theme.colors.hover, Theme.opacity.barItemHover)
                    : "transparent"
                border.width: activeFocus ? 1 : 0
                border.color: Theme.colors.focus
                activeFocusOnTab: true

                Accessible.role: Accessible.Button
                Accessible.name: root.service ? root.service.itemLabel(cell.modelData) : ""
                Accessible.description: root.service ? root.service.itemDescription(cell.modelData) : ""
                Accessible.onPressAction: root.activateItem(cell.modelData)

                TrayIcon {
                    anchors.centerIn: parent
                    trayItem: cell.modelData
                    size: Theme.metrics.trayIconSize
                }

                Rectangle {
                    visible: root.service ? root.service.needsAttention(cell.modelData) : false
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.topMargin: 5
                    anchors.rightMargin: 5
                    width: 4
                    height: 4
                    radius: 2
                    color: Theme.colors.warning
                }

                MouseArea {
                    id: cellPointer
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: event => {
                        if (event.button === Qt.RightButton) root.requestContext(cell.modelData, cell)
                        else root.activateItem(cell.modelData)
                    }
                }

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                        root.activateItem(cell.modelData)
                        event.accepted = true
                    } else if (event.key === Qt.Key_Menu
                        || (event.key === Qt.Key_F10 && (event.modifiers & Qt.ShiftModifier))) {
                        root.requestContext(cell.modelData, cell)
                        event.accepted = true
                    }
                }
            }
        }
    }
}
