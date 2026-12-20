pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "../../themes"
import "../../components"

ColumnLayout {
    id: root

    required property var audio
    property string screenName: ""

    spacing: 0

    property string activeTab: "output"
    property bool configExpanded: false

    readonly property var tabModel: [
        { value: "output", label: "Выход", icon: "volume-2" },
        { value: "input", label: "Вход", icon: "microphone" },
        { value: "applications", label: "Приложения", icon: "playlist" }
    ]
    readonly property int activeTabIndex: {
        for (let index = 0; index < root.tabModel.length; ++index) {
            if (root.tabModel[index].value === root.activeTab) return index
        }
        return 0
    }

    // Tabs
    Item {
        Layout.fillWidth: true
        implicitHeight: tabsContent.implicitHeight + Theme.metrics.soundPadding + 8

        ColumnLayout {
            id: tabsContent
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: Theme.metrics.soundPadding
            anchors.leftMargin: Theme.metrics.soundPadding
            anchors.rightMargin: Theme.metrics.soundPadding
            spacing: 0

            UnderlineTabs {
                Layout.fillWidth: true
                Layout.preferredHeight: implicitHeight
                model: root.tabModel
                currentIndex: root.activeTabIndex
                iconSize: Theme.metrics.soundTabIconSize
                iconTextGap: Theme.metrics.soundTabGap
                labelPixelSize: Theme.typography.appSize
                labelWeight: Theme.typography.weightMedium
                indicatorGap: Theme.metrics.soundTabGap
                indicatorThickness: Theme.metrics.tabIndicatorThickness
                activeColor: Theme.colors.ink
                inactiveColor: Theme.colors.inkMuted
                baseIndicatorColor: Theme.colors.borderStrong
                activeIndicatorColor: Theme.colors.ink
                previewIndicatorColor: Theme.colors.inkMuted
                onSelected: index => {
                    const tab = root.tabModel[index]
                    if (tab) root.activeTab = tab.value
                }
            }
        }
    }

    // Tab body
    Loader {
        id: tabLoader
        Layout.fillWidth: true
        Layout.preferredHeight: root.visible && item ? item.implicitHeight : 0
        visible: root.visible
        sourceComponent: root.activeTab === "output" ? outputComponent
            : root.activeTab === "input" ? inputComponent
            : applicationsComponent
        onLoaded: {
            if (item) item.width = Qt.binding(function() { return root.width })
        }
    }

    // Command errors
    Item {
        Layout.fillWidth: true
        visible: root.audio && root.audio.errorText.length > 0
        implicitHeight: errorText.implicitHeight + Theme.spacing.lg

        Text {
            id: errorText
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: Theme.metrics.soundPadding
            anchors.rightMargin: Theme.metrics.soundPadding
            anchors.topMargin: Theme.spacing.sm
            text: root.audio ? root.audio.errorText : ""
            color: Theme.colors.danger
            font.family: Theme.typography.sans
            font.pixelSize: Theme.typography.captionSize
            wrapMode: Text.WordWrap
        }
    }

    Divider { Layout.fillWidth: true }

    // Device configuration footer
    Item {
        id: configRow
        Layout.fillWidth: true
        implicitHeight: configLayout.implicitHeight + Theme.metrics.soundPadding * 2
        activeFocusOnTab: true
        opacity: root.audio && root.audio.available ? 1 : Theme.opacity.disabled

        Rectangle {
            visible: configRow.activeFocus
            anchors.fill: parent
            anchors.margins: 4
            color: "transparent"
            border.width: 1
            border.color: Theme.colors.focus
            radius: 2
        }

        RowLayout {
            id: configLayout
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: Theme.metrics.soundPadding
            anchors.leftMargin: Theme.metrics.soundPadding
            anchors.rightMargin: Theme.metrics.soundPadding
            spacing: Theme.spacing.sm

            Icon {
                Layout.alignment: Qt.AlignVCenter
                name: "adjustments-horizontal"
                size: Theme.metrics.soundDeviceIconSize
                color: configMouse.containsMouse || configRow.activeFocus
                    ? Theme.colors.ink : Theme.colors.inkMuted
            }

            Text {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                text: "Конфигурация устройств"
                color: Theme.colors.ink
                font.family: Theme.typography.sans
                font.pixelSize: Theme.typography.appSize
                font.weight: Theme.typography.weightRegular
                elide: Text.ElideRight
            }

            Icon {
                Layout.alignment: Qt.AlignVCenter
                name: root.configExpanded ? "chevron-down" : "chevron-right"
                size: 14
                color: Theme.colors.inkMuted
            }
        }

        MouseArea {
            id: configMouse
            anchors.fill: parent
            hoverEnabled: true
            enabled: root.audio && root.audio.available
            cursorShape: Qt.PointingHandCursor
            onClicked: root.configExpanded = !root.configExpanded
        }

        Accessible.role: Accessible.Button
        Accessible.name: "Конфигурация устройств"
        Accessible.description: root.configExpanded ? "Свернуть" : "Развернуть"
        Accessible.onPressAction: {
            if (root.audio && root.audio.available)
                root.configExpanded = !root.configExpanded
        }

        Keys.onPressed: event => {
            if (!root.audio || !root.audio.available) return
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter
                || event.key === Qt.Key_Space) {
                root.configExpanded = !root.configExpanded
                event.accepted = true
            }
        }
    }

    Divider {
        Layout.fillWidth: true
        visible: root.configExpanded
    }

    Loader {
        id: configLoader
        Layout.fillWidth: true
        Layout.preferredHeight: root.configExpanded && item ? item.implicitHeight : 0
        visible: root.configExpanded
        sourceComponent: root.configExpanded ? configComponent : null
        onLoaded: {
            if (item) item.width = Qt.binding(function() { return root.width })
        }
    }

    Component {
        id: outputComponent
        SoundOutputTab {
            audio: root.audio
            screenName: root.screenName
        }
    }

    Component {
        id: inputComponent
        SoundInputTab {
            audio: root.audio
            screenName: root.screenName
        }
    }

    Component {
        id: applicationsComponent
        SoundApplicationsTab {
            audio: root.audio
            screenName: root.screenName
        }
    }

    Component {
        id: configComponent
        SoundDeviceConfig { audio: root.audio }
    }
}
