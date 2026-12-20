import QtQuick
import Quickshell.Services.Notifications
import "../../themes"
import "../../components"
import "../../core/Notifications.js" as Notifications

Rectangle {
    id: root

    property var entry: null
    property var service: null

    readonly property var notification: root.entry ? root.entry.nativeNotification : null
    readonly property bool isLow: root.notification
        ? root.notification.urgency === NotificationUrgency.Low : false
    readonly property bool isCritical: root.notification
        ? root.notification.urgency === NotificationUrgency.Critical : false
    readonly property var buttonActions: {
        if (root.entry) root.entry.revision
        return Notifications.buttonActions(root.notification)
    }
    readonly property bool replyAvailable: root.notification
        ? root.notification.hasInlineReply === true : false
    readonly property bool showReplyField: root.entry ? root.entry.replyOpen === true : false
    readonly property bool showActionsRow: !root.showReplyField
        && (root.replyAvailable || root.buttonActions.length > 0)
    readonly property string avatarSource: root.notification
        ? Notifications.imageSource(root.notification.image) : ""
    readonly property bool hasAvatarHint: root.avatarSource.length > 0
    readonly property bool avatarActive: root.hasAvatarHint && avatarImage.status === Image.Ready
    readonly property color metadataColor: root.isLow
        ? Qt.alpha(Theme.colors.notificationMetadata, Theme.notifications.lowMetadataOpacity)
        : Theme.colors.notificationMetadata
    readonly property string receivedTime: {
        if (root.entry) root.entry.receivedAt
        return Notifications.formatTime(root.entry ? root.entry.receivedAt : Date.now())
    }

    width: Theme.notifications.width
    height: Theme.notifications.padding * 2 + contentArea.height
    radius: 0
    antialiasing: false
    color: Theme.colors.notificationSurface
    border.width: Theme.notifications.borderWidth
    border.color: Theme.colors.notificationBorder
    clip: false

    Rectangle {
        visible: root.isCritical
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: Theme.notifications.criticalBarWidth
        radius: 0
        color: Theme.colors.notificationCritical
        z: 3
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
        id: cardMouse
        anchors.fill: parent
        z: 0
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Notifications.defaultAction(root.notification)
            ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: mouse => {
            if (!root.service || !root.entry) return
            if (mouse.button === Qt.RightButton) root.service.dismissEntry(root.entry)
            else if (mouse.button === Qt.LeftButton) root.service.invokeDefault(root.entry)
        }
    }

    Item {
        id: contentArea
        z: 1
        x: Theme.notifications.padding
        y: Theme.notifications.padding
        width: root.width - Theme.notifications.padding * 2
        height: Math.max(Theme.notifications.iconSize, rightColumn.implicitHeight)

        Item {
            id: iconBox
            x: 0
            y: 0
            width: Theme.notifications.iconSize
            height: Theme.notifications.iconSize

            Image {
                id: avatarImage
                anchors.fill: parent
                source: root.avatarSource
                visible: root.hasAvatarHint
                fillMode: Image.PreserveAspectCrop
                smooth: true
                sourceSize.width: 128
                sourceSize.height: 128
                clip: true
            }

            AppIcon {
                anchors.fill: parent
                visible: !root.avatarActive
                appId: root.notification
                    ? String(root.notification.desktopEntry || root.notification.appName || "")
                    : ""
                themeIcon: root.notification ? String(root.notification.appIcon || "") : ""
                fallbackIcon: "app-window"
                size: Theme.notifications.iconSize
            }
        }

        Column {
            id: rightColumn
            x: Theme.notifications.iconSize + Theme.notifications.iconGap
            width: contentArea.width - x
            height: implicitHeight
            spacing: 0

            readonly property bool hasTitle: titleText.text.length > 0
            readonly property bool hasBody: bodyText.text.length > 0

            Item {
                id: metadataRow
                width: rightColumn.width
                height: Math.max(Theme.notifications.metadataIconSize,
                    appNameText.implicitHeight, timeText.implicitHeight)

                AppIcon {
                    id: metadataIcon
                    visible: root.avatarActive
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: Theme.notifications.metadataIconSize
                    height: Theme.notifications.metadataIconSize
                    appId: root.notification
                        ? String(root.notification.desktopEntry || root.notification.appName || "")
                        : ""
                    themeIcon: root.notification ? String(root.notification.appIcon || "") : ""
                    fallbackIcon: "app-window"
                    size: Theme.notifications.metadataIconSize
                }

                Text {
                    id: appNameText
                    anchors.left: metadataIcon.visible ? metadataIcon.right : parent.left
                    anchors.leftMargin: metadataIcon.visible
                        ? Theme.notifications.metadataIconGap : 0
                    anchors.right: timeText.left
                    anchors.rightMargin: Theme.notifications.metadataIconGap
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.notification ? String(root.notification.appName || "") : ""
                    color: root.metadataColor
                    font.family: Theme.typography.sans
                    font.pixelSize: Theme.notifications.metadataSize
                    font.weight: Theme.typography.weightRegular
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    textFormat: Text.PlainText
                }

                Text {
                    id: timeText
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.receivedTime
                    color: root.metadataColor
                    font.family: Theme.typography.mono
                    font.pixelSize: Theme.notifications.metadataSize
                    font.weight: Theme.typography.weightRegular
                    textFormat: Text.PlainText
                }
            }

            Item {
                id: titleItem
                visible: rightColumn.hasTitle
                width: rightColumn.width
                height: visible
                    ? Theme.notifications.stackHeaderGap + titleText.implicitHeight : 0

                Text {
                    id: titleText
                    y: Theme.notifications.stackHeaderGap
                    width: titleItem.width
                    height: implicitHeight
                    visible: text.length > 0
                    text: root.notification ? String(root.notification.summary || "") : ""
                    color: Theme.colors.notificationText
                    font.family: Theme.typography.sans
                    font.pixelSize: Theme.notifications.titleSize
                    font.weight: Theme.typography.weightMedium
                    wrapMode: Text.Wrap
                    textFormat: Text.PlainText
                }
            }

            Item {
                id: bodyItem
                visible: rightColumn.hasBody
                width: rightColumn.width
                height: visible
                    ? (rightColumn.hasTitle
                        ? Theme.notifications.titleBodyGap
                        : Theme.notifications.stackHeaderGap) + bodyText.implicitHeight
                    : 0

                Text {
                    id: bodyText
                    y: rightColumn.hasTitle
                        ? Theme.notifications.titleBodyGap
                        : Theme.notifications.stackHeaderGap
                    width: bodyItem.width
                    height: implicitHeight
                    visible: text.length > 0
                    text: root.notification ? String(root.notification.body || "") : ""
                    color: Theme.colors.notificationTextSecondary
                    font.family: Theme.typography.sans
                    font.pixelSize: Theme.notifications.bodySize
                    font.weight: Theme.typography.weightRegular
                    wrapMode: Text.Wrap
                    textFormat: Text.PlainText
                }
            }

            Item {
                id: actionsItem
                visible: root.showActionsRow
                width: rightColumn.width
                height: visible
                    ? Theme.notifications.actionsTopGap + Theme.notifications.actionHeight : 0

                NotificationActions {
                    id: actionsRow
                    y: Theme.notifications.actionsTopGap
                    width: parent.width
                    actions: root.buttonActions
                    showReply: root.replyAvailable
                    suppressed: root.showReplyField
                    revision: root.entry ? root.entry.revision : 0
                    onReplyRequested: if (root.service) root.service.beginReply(root.entry)
                    onActionTriggered: action => {
                        if (root.service) root.service.invokeAction(root.entry, action)
                    }
                    onDismissRequested: if (root.service) root.service.dismissEntry(root.entry)
                }
            }

            Item {
                id: replyItem
                visible: root.showReplyField
                width: rightColumn.width
                height: visible
                    ? Theme.notifications.actionsTopGap + replyRow.implicitHeight : 0

                NotificationReply {
                    id: replyRow
                    visible: root.showReplyField
                    y: Theme.notifications.actionsTopGap
                    width: parent.width
                    height: implicitHeight
                    entry: root.entry
                    service: root.service
                    onDismissRequested: if (root.service) root.service.dismissEntry(root.entry)
                }
            }
        }
    }
}
