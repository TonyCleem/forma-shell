pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Window
import QtQuick.Controls
import "../themes"

Item {
    id: root

    property var model: []
    property var currentValue: null
    property string placeholder: "Не выбрано"
    property string accessibleLabel: ""
    property bool openUpward: false
    property bool opened: false
    property int highlightedIndex: -1

    readonly property int optionCount: root.model ? root.model.length : 0
    readonly property int currentIndex: {
        if (!root.model || root.currentValue === null || root.currentValue === undefined)
            return -1
        for (let index = 0; index < root.model.length; ++index) {
            const item = root.model[index]
            if (!item) continue
            if (item.value === root.currentValue) return index
            if (String(item.value) === String(root.currentValue)) return index
        }
        return -1
    }
    readonly property string currentLabel: root.currentIndex >= 0
        ? String(root.model[root.currentIndex].label ?? root.model[root.currentIndex].value)
        : root.placeholder
    readonly property real menuHeight: root.optionCount * Theme.metrics.soundDropdownRowHeight + 2
    readonly property bool menuAbove: {
        if (!root.opened) return root.openUpward
        if (root.openUpward) return true
        const origin = root.mapToItem(null, 0, 0)
        const win = root.Window.window
        const screenHeight = win && win.height > 0 ? win.height : Screen.height
        if (!(screenHeight > 0)) return false
        return origin.y + root.height + 4 + root.menuHeight > screenHeight - 8
    }

    signal selected(var value)

    implicitHeight: Theme.metrics.soundDropdownHeight
    implicitWidth: 160
    activeFocusOnTab: root.enabled

    function open(): void {
        if (!root.enabled || root.optionCount <= 0) return
        root.opened = true
        root.highlightedIndex = root.currentIndex >= 0 ? root.currentIndex : 0
        menuPopup.open()
        root.forceActiveFocus()
    }

    function close(): void {
        root.opened = false
        root.highlightedIndex = -1
        if (menuPopup.opened) menuPopup.close()
        else root.forceActiveFocus()
    }

    function toggle(): void {
        if (root.opened) root.close()
        else root.open()
    }

    function selectIndex(index: int): void {
        if (index < 0 || index >= root.optionCount) return
        const item = root.model[index]
        root.close()
        if (!item) return
        if (item.value !== root.currentValue) root.selected(item.value)
    }

    function handleKey(event: var): void {
        if (!root.enabled) return
        if (root.opened) {
            if (event.key === Qt.Key_Escape || event.key === Qt.Key_Tab
                || event.key === Qt.Key_Backtab) {
                root.close()
                event.accepted = true
            } else if (event.key === Qt.Key_Down) {
                root.highlightedIndex = (root.highlightedIndex + 1 + root.optionCount)
                    % root.optionCount
                event.accepted = true
            } else if (event.key === Qt.Key_Up) {
                root.highlightedIndex = (root.highlightedIndex - 1 + root.optionCount)
                    % root.optionCount
                event.accepted = true
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter
                || event.key === Qt.Key_Space) {
                root.selectIndex(root.highlightedIndex)
                event.accepted = true
            }
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter
            || event.key === Qt.Key_Space || event.key === Qt.Key_Down) {
            root.open()
            event.accepted = true
        } else if (event.key === Qt.Key_Up) {
            root.open()
            if (root.optionCount > 0) root.highlightedIndex = root.optionCount - 1
            event.accepted = true
        }
    }

    onEnabledChanged: {
        if (!root.enabled) root.close()
    }
    onModelChanged: {
        if (root.opened && root.optionCount === 0) root.close()
    }
    Rectangle {
        id: button
        anchors.fill: parent
        color: !root.enabled ? Theme.colors.surfaceRaised
            : buttonMouse.pressed ? Theme.colors.pressed
            : buttonMouse.containsMouse ? Theme.colors.hover
            : Theme.colors.surfaceRaised
        border.width: 1
        border.color: (root.activeFocus || root.opened) ? Theme.colors.focus
            : Theme.colors.border
        radius: Theme.radii.dropdown
        antialiasing: false
    }

    Text {
        anchors.left: parent.left
        anchors.leftMargin: Theme.spacing.md
        anchors.right: chevron.left
        anchors.rightMargin: Theme.spacing.xs
        anchors.verticalCenter: parent.verticalCenter
        text: root.currentLabel
        color: root.enabled ? Theme.colors.ink : Theme.colors.inkMuted
        font.family: Theme.typography.sans
        font.pixelSize: Theme.typography.labelSize
        font.weight: Theme.typography.weightRegular
        elide: Text.ElideRight
    }

    Icon {
        id: chevron
        anchors.right: parent.right
        anchors.rightMargin: Theme.spacing.xs + 2
        anchors.verticalCenter: parent.verticalCenter
        name: root.opened ? "chevron-up" : "chevron-down"
        size: 14
        color: Theme.colors.inkMuted
    }

    MouseArea {
        id: buttonMouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.enabled
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.toggle()
    }

    Accessible.role: Accessible.Button
    Accessible.name: root.accessibleLabel.length > 0
        ? root.accessibleLabel + ": " + root.currentLabel
        : root.currentLabel
    Accessible.description: "Раскрывающийся список"
    Accessible.onPressAction: root.toggle()

    Keys.onPressed: event => root.handleKey(event)

    Popup {
        id: menuPopup

        x: 0
        y: root.menuAbove ? -root.menuHeight - 2 : root.height + 2
        width: root.width
        height: root.menuHeight
        padding: 0
        margins: 0
        focus: false
        modal: false
        closePolicy: Popup.CloseOnPressOutside
        onClosed: {
            root.opened = false
            root.highlightedIndex = -1
            root.forceActiveFocus()
        }

        background: Rectangle {
            color: Theme.colors.surfaceRaised
            border.width: 1
            border.color: Theme.colors.borderStrong
            radius: Theme.radii.dropdown
            antialiasing: false
        }

        contentItem: Item {
            width: root.width
            height: root.menuHeight

            Column {
                id: optionsColumn
                x: 1
                y: 1
                width: root.width - 2

                Repeater {
                    model: root.model

                    Rectangle {
                        id: option
                        required property var modelData
                        required property int index
                        readonly property bool current: option.index === root.currentIndex
                        readonly property bool highlighted: option.index === root.highlightedIndex

                        width: optionsColumn.width
                        height: Theme.metrics.soundDropdownRowHeight
                        radius: Theme.radii.dropdown
                        antialiasing: false
                        color: option.highlighted || optionMouse.containsMouse
                            ? Theme.colors.selected
                            : option.current ? Theme.colors.hover : "transparent"

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: Theme.spacing.md
                            anchors.right: parent.right
                            anchors.rightMargin: Theme.spacing.md
                            anchors.verticalCenter: parent.verticalCenter
                            text: option.modelData
                                ? String(option.modelData.label ?? option.modelData.value ?? "")
                                : ""
                            color: Theme.colors.ink
                            font.family: Theme.typography.sans
                            font.pixelSize: Theme.typography.labelSize
                            font.weight: option.current
                                ? Theme.typography.weightMedium : Theme.typography.weightRegular
                            elide: Text.ElideRight
                        }

                        MouseArea {
                            id: optionMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton
                            cursorShape: Qt.PointingHandCursor
                            onEntered: root.highlightedIndex = option.index
                            onClicked: root.selectIndex(option.index)
                        }
                    }
                }
            }
        }
    }
}
