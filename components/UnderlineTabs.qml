pragma ComponentBehavior: Bound

import QtQuick
import "../themes"

Item {
    id: root

    property var model: []
    property int currentIndex: -1
    property bool interactive: true
    property bool busy: false

    property real iconSize: Theme.metrics.controlIconSize
    property real iconTextGap: Theme.spacing.md
    property real labelPixelSize: Theme.typography.labelSize
    property int labelWeight: Theme.typography.weightMedium
    property string labelFontFamily: Theme.typography.sans
    property real indicatorGap: Theme.spacing.md
    property real indicatorThickness: Theme.metrics.tabIndicatorThickness
    property real indicatorRadius: 0

    property color activeColor: Theme.colors.ink
    property color inactiveColor: Theme.colors.inkMuted
    property color baseIndicatorColor: Theme.colors.borderStrong
    property color activeIndicatorColor: Theme.colors.ink
    property color previewIndicatorColor: Theme.colors.inkMuted

    property int hoveredIndex: -1
    property int focusedIndex: -1

    readonly property int count: root.model ? root.model.length : 0
    readonly property real tabWidth: root.count > 0 ? root.width / root.count : 0
    readonly property bool hasIcons: {
        if (!root.model) return false
        for (let index = 0; index < root.model.length; ++index) {
            const item = root.model[index]
            if (item && item.icon !== undefined && item.icon !== null
                && String(item.icon).length > 0) return true
        }
        return false
    }
    readonly property real labelHeight: measureLabel.implicitHeight
    readonly property real contentHeight: (root.hasIcons
        ? root.iconSize + root.iconTextGap : 0) + root.labelHeight
    readonly property int previewIndex: {
        if (!root.interactive || root.busy || !root.enabled) return -1
        if (root.focusedIndex >= 0 && root.focusedIndex !== root.currentIndex)
            return root.focusedIndex
        if (root.hoveredIndex >= 0 && root.hoveredIndex !== root.currentIndex)
            return root.hoveredIndex
        return -1
    }

    implicitHeight: root.count > 0
        ? root.contentHeight + root.indicatorGap + root.indicatorThickness
        : 0

    signal selected(int index)

    function activate(index: int): void {
        if (!root.interactive || root.busy || !root.enabled) return
        if (index < 0 || index >= root.count) return
        const item = root.model[index]
        if (!item || item.enabled === false) return
        root.selected(index)
    }

    Text {
        id: measureLabel
        visible: false
        text: "Ag"
        font.family: root.labelFontFamily
        font.pixelSize: root.labelPixelSize
        font.weight: root.labelWeight
    }

    Rectangle {
        id: baseLine
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: root.indicatorThickness
        radius: root.indicatorRadius
        color: root.baseIndicatorColor
        antialiasing: root.indicatorRadius > 0
    }

    Rectangle {
        visible: root.previewIndex >= 0
        x: root.previewIndex * root.tabWidth
        anchors.bottom: parent.bottom
        width: root.tabWidth
        height: root.indicatorThickness
        radius: root.indicatorRadius
        color: root.previewIndicatorColor
        antialiasing: root.indicatorRadius > 0
    }

    Rectangle {
        visible: root.currentIndex >= 0 && root.currentIndex < root.count
        x: root.currentIndex * root.tabWidth
        anchors.bottom: parent.bottom
        width: root.tabWidth
        height: root.indicatorThickness
        radius: root.indicatorRadius
        color: root.activeIndicatorColor
        antialiasing: root.indicatorRadius > 0
    }

    Repeater {
        model: root.model

        Item {
            id: tab
            required property var modelData
            required property int index

            readonly property bool active: root.currentIndex === tab.index
            readonly property bool available: !tab.modelData
                || tab.modelData.enabled !== false
            readonly property bool hasIcon: tab.modelData
                && tab.modelData.icon !== undefined && tab.modelData.icon !== null
                && String(tab.modelData.icon).length > 0
            readonly property bool canInteract: root.interactive && root.enabled
                && !root.busy && tab.available

            x: tab.index * root.tabWidth
            y: 0
            width: root.tabWidth
            height: root.height
            opacity: tab.available ? 1 : Theme.opacity.disabled
            activeFocusOnTab: root.interactive && tab.available

            Accessible.role: Accessible.Button
            Accessible.name: tab.modelData && tab.modelData.label !== undefined
                ? String(tab.modelData.label) : ""
            Accessible.description: tab.active ? "Активный режим"
                : !tab.available && tab.modelData
                    && tab.modelData.disabledDescription !== undefined
                    ? String(tab.modelData.disabledDescription)
                : !tab.available ? "Недоступно"
                : root.busy ? "Переключение"
                : tab.modelData && tab.modelData.actionDescription !== undefined
                    ? String(tab.modelData.actionDescription)
                    : "Выбрать"
            Accessible.onPressAction: {
                if (tab.canInteract) root.activate(tab.index)
            }

            onActiveFocusChanged: {
                if (activeFocus) root.focusedIndex = tab.index
                else if (root.focusedIndex === tab.index) root.focusedIndex = -1
            }

            Icon {
                visible: tab.hasIcon
                anchors.horizontalCenter: parent.horizontalCenter
                y: 0
                name: tab.hasIcon ? String(tab.modelData.icon) : ""
                size: root.iconSize
                color: tab.active ? root.activeColor : root.inactiveColor
            }

            Text {
                id: label
                anchors.horizontalCenter: parent.horizontalCenter
                y: tab.hasIcon ? root.iconSize + root.iconTextGap : 0
                text: tab.modelData && tab.modelData.label !== undefined
                    ? String(tab.modelData.label) : ""
                color: tab.active ? root.activeColor : root.inactiveColor
                font.family: root.labelFontFamily
                font.pixelSize: root.labelPixelSize
                font.weight: root.labelWeight
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.NoWrap
            }

            MouseArea {
                id: pointer
                anchors.fill: parent
                hoverEnabled: true
                enabled: tab.canInteract
                cursorShape: tab.canInteract
                    ? Qt.PointingHandCursor : Qt.ArrowCursor
                onEntered: root.hoveredIndex = tab.index
                onExited: {
                    if (root.hoveredIndex === tab.index) root.hoveredIndex = -1
                }
                onClicked: root.activate(tab.index)
            }

            onVisibleChanged: {
                if (!visible && root.hoveredIndex === tab.index) root.hoveredIndex = -1
                if (!visible && root.focusedIndex === tab.index) root.focusedIndex = -1
            }

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter
                    || event.key === Qt.Key_Space) {
                    if (tab.canInteract) root.activate(tab.index)
                    event.accepted = true
                }
            }
        }
    }
}
