import QtQuick
import "../../themes"

Item {
    id: root

    property var service: null
    property var screenshotService: null
    property string screenName: ""
    property bool alignRight: true

    readonly property var entries: root.service
        ? root.service.entriesForScreen(root.screenName) : []
    readonly property real contentWidth: {
        let widest = 0
        for (let index = 0; index < root.entries.length; ++index) {
            const entry = root.entries[index]
            const width = entry.kind === "screenshot"
                ? Theme.notifications.screenshot.width : Theme.notifications.width
            if (width > widest) widest = width
        }
        return widest
    }

    width: root.contentWidth
    height: column.implicitHeight
    implicitWidth: width
    implicitHeight: height

    Column {
        id: column
        width: root.width
        spacing: Theme.notifications.gap

        Repeater {
            model: root.entries

            Item {
                id: slot
                required property var modelData

                readonly property bool isScreenshot: slot.modelData.kind === "screenshot"
                readonly property real cardWidth: slot.isScreenshot
                    ? Theme.notifications.screenshot.width : Theme.notifications.width

                width: column.width
                height: cardLoader.item ? cardLoader.item.height : 0

                Loader {
                    id: cardLoader
                    x: root.alignRight ? parent.width - width : 0
                    width: slot.cardWidth
                    sourceComponent: slot.isScreenshot ? screenshotComponent : standardComponent

                    Binding {
                        target: cardLoader.item
                        property: "entry"
                        value: slot.modelData
                        when: cardLoader.item !== null
                    }
                    Binding {
                        target: cardLoader.item
                        property: "service"
                        value: root.service
                        when: cardLoader.item !== null
                    }
                    Binding {
                        target: cardLoader.item
                        property: "screenshotService"
                        value: root.screenshotService
                        when: slot.isScreenshot && cardLoader.item !== null
                    }
                }
            }
        }
    }

    Component {
        id: standardComponent

        NotificationCard {}
    }

    Component {
        id: screenshotComponent

        ScreenshotNotification {}
    }
}
