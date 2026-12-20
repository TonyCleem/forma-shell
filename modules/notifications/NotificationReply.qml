import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import "../../themes"
import "../../components"

ColumnLayout {
    id: root

    property var entry: null
    property var service: null

    signal dismissRequested()

    readonly property real fieldHeight: {
        if (!input) return Theme.notifications.reply.fieldHeight
        const height = Number(input.contentHeight) + Theme.notifications.reply.paddingY * 2
        return Math.min(Theme.notifications.reply.maxHeight,
            Math.max(Theme.notifications.reply.fieldHeight, Math.ceil(height)))
    }
    readonly property bool canSend: input ? input.text.trim().length > 0 : false

    spacing: Theme.notifications.reply.cancelGap
    visible: false

    function syncDraft(): void {
        if (!input) return
        input.text = root.entry ? String(root.entry.replyDraft || "") : ""
        ensureCursorVisible()
    }

    function updateDraft(): void {
        if (root.entry) root.entry.replyDraft = input.text
    }

    function focusInput(): void {
        if (!root.visible || !input) return
        if (!input.activeFocus) input.forceActiveFocus()
    }

    function ensureCursorVisible(): void {
        if (!flick || !input) return
        const rect = input.cursorRectangle
        const bottom = rect.y + rect.height
        if (bottom > flick.contentY + flick.height)
            flick.contentY = bottom - flick.height
        else if (rect.y < flick.contentY)
            flick.contentY = rect.y
        const maximum = Math.max(0, input.contentHeight - flick.height)
        flick.contentY = Math.max(0, Math.min(maximum, flick.contentY))
    }

    function submit(): void {
        if (!root.canSend || !root.service || !root.entry) return
        const text = input.text
        if (text.trim().length === 0) return
        root.service.sendReply(root.entry, text)
    }

    function cancel(): void {
        if (root.service && root.entry) root.service.endReply(root.entry)
    }

    onVisibleChanged: {
        if (visible) {
            syncDraft()
            focusTimer.restart()
        }
    }

    Component.onCompleted: {
        if (root.visible) {
            syncDraft()
            focusTimer.restart()
        }
    }

    Connections {
        target: root.Window.window
        function onActiveChanged(): void {
            if (root.visible && root.Window.window && root.Window.window.active)
                root.focusInput()
        }
    }

    Timer {
        id: focusTimer
        interval: 0
        repeat: false
        onTriggered: root.focusInput()
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.notifications.reply.gap

        Item {
            id: fieldBox
            Layout.fillWidth: true
            Layout.preferredHeight: root.fieldHeight
            implicitHeight: root.fieldHeight
            implicitWidth: 0

            Rectangle {
                anchors.fill: parent
                radius: 0
                antialiasing: false
                color: Theme.colors.notificationInput
                border.width: 1
                border.color: input.activeFocus ? Theme.colors.notificationInputFocus
                    : Theme.colors.notificationInputBorder
            }

            Flickable {
                id: flick
                x: Theme.notifications.reply.paddingX
                y: Theme.notifications.reply.paddingY
                width: fieldBox.width - Theme.notifications.reply.paddingX * 2
                height: fieldBox.height - Theme.notifications.reply.paddingY * 2
                clip: true
                contentWidth: width
                contentHeight: input.contentHeight
                boundsBehavior: Flickable.StopAtBounds
                interactive: false

                TextEdit {
                    id: input
                    width: flick.width
                    height: Math.max(flick.height, contentHeight)
                    color: Theme.colors.notificationText
                    selectionColor: Theme.colors.notificationButtonHover
                    selectedTextColor: Theme.colors.notificationText
                    font.family: Theme.typography.sans
                    font.pixelSize: Theme.notifications.reply.fontSize
                    font.weight: Theme.typography.weightRegular
                    wrapMode: TextEdit.Wrap
                    textFormat: TextEdit.PlainText
                    selectByMouse: true
                    clip: false
                    activeFocusOnTab: true

                    onTextChanged: root.updateDraft()
                    onCursorRectangleChanged: root.ensureCursorVisible()

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            if (event.modifiers & Qt.ShiftModifier) {
                                const position = input.cursorPosition
                                input.insert(position, "\n")
                                input.cursorPosition = position + 1
                                root.updateDraft()
                            } else {
                                root.submit()
                            }
                            event.accepted = true
                        } else if (event.key === Qt.Key_Escape) {
                            root.cancel()
                            event.accepted = true
                        }
                    }
                }
            }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: Theme.notifications.reply.paddingX
                anchors.top: parent.top
                anchors.topMargin: Theme.notifications.reply.paddingY
                visible: input.text.length === 0
                text: "Написать ответ…"
                color: Theme.colors.notificationMetadata
                font.family: Theme.typography.sans
                font.pixelSize: Theme.notifications.reply.fontSize
                font.weight: Theme.typography.weightRegular
                textFormat: Text.PlainText
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.RightButton
                onClicked: root.dismissRequested()
            }
        }

        Rectangle {
            id: sendButton
            Layout.preferredWidth: Theme.notifications.reply.sendSize
            Layout.preferredHeight: Theme.notifications.reply.sendSize
            Layout.alignment: Qt.AlignTop
            implicitWidth: Theme.notifications.reply.sendSize
            implicitHeight: Theme.notifications.reply.sendSize
            radius: 0
            antialiasing: false
            color: !root.canSend ? Theme.colors.notificationSendDisabled
                : sendMouse.pressed ? Theme.colors.notificationSendPressed
                : sendMouse.containsMouse ? Theme.colors.notificationSendHover
                : Theme.colors.notificationSend
            opacity: root.canSend ? 1 : Theme.opacity.disabled

            Accessible.role: Accessible.Button
            Accessible.name: "Отправить"
            Accessible.onPressAction: root.submit()

            Icon {
                anchors.centerIn: parent
                name: "arrow-up"
                size: Theme.notifications.reply.iconSize
                color: root.canSend ? Theme.colors.notificationSendInk
                    : Theme.colors.notificationSendDisabledInk
            }

            MouseArea {
                id: sendMouse
                anchors.fill: parent
                hoverEnabled: true
                enabled: root.canSend
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: root.canSend ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: mouse => {
                    if (mouse.button === Qt.RightButton) root.dismissRequested()
                    else root.submit()
                }
            }
        }
    }

    Item {
        Layout.fillWidth: true
        Layout.preferredHeight: Theme.notifications.reply.cancelHeight

        Text {
            id: cancelLabel
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: "Отмена"
            color: cancelMouse.containsMouse ? Theme.colors.notificationText
                : Theme.colors.notificationMetadata
            font.family: Theme.typography.sans
            font.pixelSize: Theme.notifications.reply.cancelFontSize
            font.weight: Theme.typography.weightMedium
            textFormat: Text.PlainText
        }

        MouseArea {
            id: cancelMouse
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: cancelLabel.implicitWidth + Theme.spacing.md
            height: parent.height
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) root.dismissRequested()
                else root.cancel()
            }
        }
    }
}
