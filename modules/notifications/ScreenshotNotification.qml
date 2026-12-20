import QtQuick
import "../../themes"
import "../../components"
import "../../core/Notifications.js" as Notifications

Rectangle {
    id: root

    property var entry: null
    property var service: null
    property var screenshotService: null
    property string tooltipText: ""
    property real tooltipAnchorX: 0

    readonly property string filePath: root.entry ? String(root.entry.filePath || "") : ""
    readonly property string source: Notifications.fileUrl(root.filePath)
    readonly property real contentInset: Theme.notifications.borderWidth
        + Theme.notifications.screenshot.padding
    readonly property real innerWidth: Theme.notifications.screenshot.width
        - root.contentInset * 2
    readonly property real previewHeight: {
        const width = previewImage.implicitWidth
        const height = previewImage.implicitHeight
        const fallback = Math.round(root.innerWidth * 9 / 16)
        if (!(width > 0) || !(height > 0)) return fallback
        const maxHeight = Theme.notifications.screenshot.maxPreviewHeight
        const scale = Math.min(root.innerWidth / width, maxHeight / height)
        return Math.max(1, Math.round(height * scale))
    }
    readonly property real buttonWidth: Math.max(0,
        (root.innerWidth - Theme.notifications.screenshot.buttonGap * 3) / 4)

    width: Theme.notifications.screenshot.width
    height: Theme.notifications.borderWidth * 2
        + Theme.notifications.screenshot.padding * 2
        + root.previewHeight + Theme.notifications.screenshot.gap
        + Theme.notifications.screenshot.buttonHeight
    radius: 0
    antialiasing: false
    color: Theme.colors.notificationSurface
    border.width: Theme.notifications.borderWidth
    border.color: Theme.colors.notificationBorder

    function runAction(action: string): void {
        if (!root.screenshotService || !root.filePath) return
        if (action === "edit") root.screenshotService.editImage(root.filePath)
        else if (action === "copy") root.screenshotService.copyImage(root.filePath)
        else if (action === "reveal") root.screenshotService.revealInFolder(root.filePath)
        else if (action === "trash") root.screenshotService.trashFile(root.filePath)
    }

    function dismiss(): void {
        if (root.service && root.entry) root.service.dismissEntry(root.entry)
    }

    HoverHandler {
        id: cardHover
        onHoveredChanged: {
            if (!root.entry || !root.service) return
            if (hovered) root.service.hold(root.entry, "hover")
            else root.service.release(root.entry, "hover")
        }
    }

    Component.onDestruction: {
        if (root.entry && root.service) root.service.release(root.entry, "hover")
    }

    MouseArea {
        anchors.fill: parent
        z: 0
        acceptedButtons: Qt.RightButton
        onClicked: root.dismiss()
    }

    Rectangle {
        id: previewBox
        x: root.contentInset
        y: root.contentInset
        width: root.innerWidth
        height: root.previewHeight
        color: Theme.colors.notificationInput
        radius: 0
        antialiasing: false
        clip: true

        Image {
            id: previewImage
            anchors.fill: parent
            source: root.source
            fillMode: Image.PreserveAspectFit
            smooth: true
            mipmap: true
            visible: status === Image.Ready
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) root.dismiss()
                else if (root.screenshotService)
                    root.screenshotService.openImage(root.filePath)
            }
        }
    }

    Row {
        id: toolbar
        x: root.contentInset
        y: previewBox.y + previewBox.height + Theme.notifications.screenshot.gap
        width: root.innerWidth
        height: Theme.notifications.screenshot.buttonHeight
        spacing: Theme.notifications.screenshot.buttonGap

        Repeater {
            model: [
                { icon: "photo-edit", tooltip: "Редактировать изображение", action: "edit" },
                { icon: "copy", tooltip: "Копировать изображение", action: "copy" },
                { icon: "folder-open", tooltip: "Показать в папке", action: "reveal" },
                { icon: "trash", tooltip: "Переместить в корзину", action: "trash" }
            ]

            Rectangle {
                id: toolButton
                required property var modelData
                required property int index

                width: root.buttonWidth
                height: Theme.notifications.screenshot.buttonHeight
                radius: 0
                antialiasing: false
                color: buttonMouse.pressed ? Theme.colors.notificationButtonPressed
                    : buttonMouse.containsMouse ? Theme.colors.notificationButtonHover
                    : Theme.colors.notificationButton

                Accessible.role: Accessible.Button
                Accessible.name: String(toolButton.modelData.tooltip)
                Accessible.onPressAction: root.runAction(toolButton.modelData.action)

                Icon {
                    anchors.centerIn: parent
                    name: String(toolButton.modelData.icon)
                    size: Theme.notifications.screenshot.iconSize
                    color: Theme.colors.notificationText
                }

                MouseArea {
                    id: buttonMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onEntered: {
                        root.tooltipText = String(toolButton.modelData.tooltip)
                        root.tooltipAnchorX = root.contentInset + toolButton.x + toolButton.width / 2
                    }
                    onExited: {
                        if (root.tooltipText === String(toolButton.modelData.tooltip))
                            root.tooltipText = ""
                    }
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton) root.dismiss()
                        else root.runAction(String(toolButton.modelData.action))
                    }
                }
            }
        }
    }

    Rectangle {
        id: tooltip
        visible: root.tooltipText.length > 0
        z: 20
        width: tooltipLabel.implicitWidth + Theme.notifications.screenshot.tooltipPaddingX * 2
        height: Theme.notifications.screenshot.tooltipHeight
        x: Math.max(root.border.width + Theme.notifications.screenshot.padding,
            Math.min(root.width - root.border.width - Theme.notifications.screenshot.padding - width,
                root.tooltipAnchorX - width / 2))
        y: toolbar.y - height - Theme.notifications.screenshot.tooltipGap
        radius: 0
        antialiasing: false
        color: Theme.colors.notificationSurface
        border.width: 1
        border.color: Theme.colors.notificationBorder

        Text {
            id: tooltipLabel
            anchors.centerIn: parent
            text: root.tooltipText
            color: Theme.colors.notificationText
            font.family: Theme.typography.sans
            font.pixelSize: Theme.notifications.screenshot.tooltipFontSize
            font.weight: Theme.typography.weightRegular
            textFormat: Text.PlainText
        }
    }
}
