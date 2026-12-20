import QtQuick
import "../../themes"
import "../../core/Notifications.js" as Notifications

Item {
    id: root

    property var actions: []
    property bool showReply: false
    property bool suppressed: false
    property string replyLabel: "Ответить"
    property int revision: 0
    property bool enabled: true

    signal actionTriggered(var action)
    signal replyRequested()
    signal dismissRequested()

    readonly property var buttons: {
        root.revision
        const result = []
        if (root.showReply) result.push({ kind: "reply", action: null, label: root.replyLabel })
        for (let index = 0; index < root.actions.length; ++index) {
            const action = root.actions[index]
            result.push({
                kind: "action",
                action: action,
                label: Notifications.actionLabel(action)
            })
        }
        return result
    }
    readonly property int count: root.buttons.length
    readonly property real buttonWidth: root.count > 0
        ? Math.max(0, (root.width - Theme.notifications.actionGap * (root.count - 1)) / root.count)
        : 0

    visible: root.count > 0 && !root.suppressed
    height: visible ? Theme.notifications.actionHeight : 0
    implicitHeight: height
    implicitWidth: root.width

    Row {
        anchors.left: parent.left
        anchors.right: parent.right
        height: root.height
        spacing: Theme.notifications.actionGap

        Repeater {
            model: root.buttons

            Rectangle {
                id: button
                required property var modelData
                required property int index

                readonly property bool keyboardActive: activeFocus
                width: root.buttonWidth
                height: Theme.notifications.actionHeight
                radius: 0
                antialiasing: false
                color: !root.enabled ? Theme.colors.notificationButton
                    : buttonMouse.pressed ? Theme.colors.notificationButtonPressed
                    : buttonMouse.containsMouse ? Theme.colors.notificationButtonHover
                    : Theme.colors.notificationButton
                border.width: activeFocus ? 1 : 0
                border.color: Theme.colors.focus
                opacity: root.enabled ? 1 : Theme.opacity.disabled
                activeFocusOnTab: root.enabled

                Accessible.role: Accessible.Button
                Accessible.name: String(button.modelData.label || "")
                Accessible.onPressAction: button.activate()

                function activate(): void {
                    if (!root.enabled) return
                    if (button.modelData.kind === "reply") root.replyRequested()
                    else root.actionTriggered(button.modelData.action)
                }

                Text {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: Theme.notifications.actionPaddingX
                    anchors.rightMargin: Theme.notifications.actionPaddingX
                    anchors.verticalCenter: parent.verticalCenter
                    text: String(button.modelData.label || "")
                    color: root.enabled ? Theme.colors.notificationText : Theme.colors.notificationMetadata
                    font.family: Theme.typography.sans
                    font.pixelSize: Theme.notifications.actionFontSize
                    font.weight: Theme.typography.weightMedium
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                }

                MouseArea {
                    id: buttonMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: root.enabled
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton) root.dismissRequested()
                        else button.activate()
                    }
                }

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter
                        || event.key === Qt.Key_Space) {
                        button.activate()
                        event.accepted = true
                    }
                }
            }
        }
    }
}
