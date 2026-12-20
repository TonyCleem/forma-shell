pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../../themes"
import "../../components"

PanelWindow {
    id: root

    required property ShellScreen output
    required property var state

    property string query: ""
    property int selectedIndex: 0

    readonly property bool visibleHere: state.launcherOpen && state.launcherScreen === output.name

    readonly property var applications: {
        const entries = DesktopEntries.applications.values.filter(entry => !entry.noDisplay && entry.name)
        entries.sort((first, second) => String(first.name).localeCompare(String(second.name), "ru"))
        return entries
    }

    readonly property var results: {
        const value = query.trim().toLowerCase()
        if (value.length === 0) return applications
        const tokens = value.split(/\s+/)
        return applications.filter(entry => {
            const haystack = [
                entry.name, entry.genericName, entry.comment, entry.keywords,
                entry.id, entry.startupClass
            ].filter(part => part).join(" ").toLowerCase()
            return tokens.every(token => haystack.includes(token))
        })
    }

    readonly property real availableWidth: root.width
    readonly property real availableHeight: Math.max(0, root.height - Theme.metrics.barHeight)
    readonly property real visibleRowsContentHeight: Theme.metrics.launcherVisibleRows
        * Theme.metrics.launcherRowHeight
        + Math.max(0, Theme.metrics.launcherVisibleRows - 1) * Theme.metrics.launcherRowGap
    readonly property real panelChromeHeight: Theme.metrics.launcherBorderWidth * 2
        + Theme.metrics.launcherSearchHeight + Theme.metrics.launcherFooterHeight
        + Theme.metrics.dividerThickness * 2 + Theme.metrics.launcherListPadding * 2
    readonly property real compactPanelHeight: root.panelChromeHeight + root.visibleRowsContentHeight
    readonly property real panelWidth: Math.min(Theme.metrics.launcherWidth, root.availableWidth)
    readonly property real panelHeight: Math.min(root.compactPanelHeight,
        Math.min(Theme.metrics.launcherMaxHeight, root.availableHeight))
    readonly property real listViewportHeight: Math.max(0,
        root.panelHeight - root.panelChromeHeight)

    function entryKey(entry: var): string {
        return String(entry?.id || entry?.startupClass || entry?.name || "")
    }

    function moveSelection(delta: int): void {
        if (results.length === 0) return
        selectedIndex = (selectedIndex + delta + results.length) % results.length
    }

    function launch(entry: var): void {
        if (!entry) return
        state.closeLauncher()
        Qt.callLater(function() {
            try {
                entry.execute()
            } catch (error) {
                console.warn("Forma: failed to launch application:", error)
            }
        })
    }

    function launchSelected(): void {
        if (selectedIndex < 0 || selectedIndex >= results.length) return
        launch(results[selectedIndex])
    }

    onVisibleChanged: {
        if (visibleHere) {
            query = ""
            searchField.text = ""
            selectedIndex = 0
            resultList.positionViewAtBeginning()
            Qt.callLater(searchField.forceInputFocus)
        }
    }

    onResultsChanged: {
        selectedIndex = 0
        Qt.callLater(resultList.positionViewAtBeginning)
    }

    onSelectedIndexChanged: {
        if (selectedIndex >= 0 && selectedIndex < resultList.count)
            Qt.callLater(function() {
                if (selectedIndex >= 0 && selectedIndex < resultList.count)
                    resultList.positionViewAtIndex(selectedIndex, ListView.Contain)
            })
    }

    visible: visibleHere
    screen: output
    anchors {
        top: true
        left: true
        right: true
        bottom: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "forma-launcher"
    WlrLayershell.keyboardFocus: visibleHere ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Theme.colors.shadow, Theme.opacity.scrim)
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.state.closeLauncher()
    }

    Rectangle {
        id: panel
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: Theme.metrics.barHeight / 2
        width: root.panelWidth
        height: root.panelHeight
        color: Theme.colors.launcherSurface
        border.width: Theme.metrics.launcherBorderWidth
        border.color: Theme.colors.launcherBorder
        radius: Theme.radii.launcher

        MouseArea {
            z: -1
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: mouse => mouse.accepted = true
        }

        Column {
            id: panelLayout
            x: panel.border.width
            y: panel.border.width
            width: panel.width - panel.border.width * 2

            Item {
                id: searchRow
                width: panelLayout.width
                height: Theme.metrics.launcherSearchHeight

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.metrics.launcherSearchPadding
                    anchors.rightMargin: Theme.metrics.launcherSearchPadding
                    spacing: Theme.metrics.launcherSearchGap

                    Icon {
                        Layout.alignment: Qt.AlignVCenter
                        name: "search"
                        color: Theme.colors.launcherTextSecondary
                        size: Theme.metrics.controlIconSize
                    }

                    FormTextField {
                        id: searchField
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        framed: false
                        fieldHeight: Theme.metrics.launcherSearchHeight
                        fontSize: Theme.typography.launcherTextSize
                        horizontalPadding: 0
                        textColor: Theme.colors.launcherText
                        placeholderColor: Theme.colors.launcherTextSecondary
                        selectedTextColor: Theme.colors.launcherTextActive
                        placeholderText: "Поиск приложений…"
                        text: root.query
                        onTextEdited: value => root.query = value
                        onAccepted: root.launchSelected()
                        onCancelled: root.state.closeLauncher()
                        onUpPressed: root.moveSelection(-1)
                        onDownPressed: root.moveSelection(1)
                    }
                }
            }

            Divider {
                width: parent.width
                color: Theme.colors.launcherDivider
                opacity: 1
            }

            Item {
                id: listZone
                width: panelLayout.width
                height: root.listViewportHeight + Theme.metrics.launcherListPadding * 2

                ListView {
                    id: resultList
                    x: Theme.metrics.launcherListPadding
                    y: Theme.metrics.launcherListPadding
                    width: parent.width - Theme.metrics.launcherListPadding * 2
                    height: root.listViewportHeight
                    visible: root.results.length > 0
                    model: root.results
                    clip: true
                    spacing: Theme.metrics.launcherRowGap
                    boundsBehavior: Flickable.StopAtBounds
                    flickableDirection: Flickable.VerticalFlick
                    interactive: contentHeight > height

                    delegate: Rectangle {
                        id: row
                        required property var modelData
                        required property int index

                        readonly property bool selected: index === root.selectedIndex
                        readonly property bool hovered: rowPointer.containsMouse

                        width: resultList.width
                        height: Theme.metrics.launcherRowHeight
                        radius: 0
                        color: selected ? Theme.colors.launcherRowActive
                            : hovered ? Theme.colors.launcherRowHover
                            : "transparent"

                        Accessible.role: Accessible.Button
                        Accessible.name: String(modelData.name || "")
                        Accessible.description: String(modelData.genericName || modelData.comment || "")
                        Accessible.onPressAction: root.launch(row.modelData)

                        Rectangle {
                            width: Theme.metrics.launcherIndicatorWidth
                            height: parent.height
                            color: row.selected ? Theme.colors.launcherIndicator : "transparent"
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Theme.metrics.launcherIndicatorWidth
                                + Theme.metrics.launcherRowPadding
                            anchors.rightMargin: Theme.metrics.launcherRowPadding
                            spacing: Theme.metrics.launcherIconTextGap

                            Rectangle {
                                Layout.alignment: Qt.AlignVCenter
                                implicitWidth: Theme.metrics.launcherIconContainerSize
                                implicitHeight: Theme.metrics.launcherIconContainerSize
                                radius: 0
                                color: row.selected
                                    ? Theme.colors.launcherIconActiveBg
                                    : Theme.colors.launcherIconBg
                                border.width: Theme.metrics.launcherBorderWidth
                                border.color: row.selected
                                    ? Theme.colors.launcherIconActiveBorder
                                    : Theme.colors.launcherIconBorder

                                AppIcon {
                                    anchors.centerIn: parent
                                    size: Theme.metrics.launcherIconSize
                                    themeIcon: String(row.modelData.icon || "")
                                    appId: root.entryKey(row.modelData)
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                spacing: Theme.metrics.launcherRowTitleGap

                                Text {
                                    Layout.fillWidth: true
                                    text: String(row.modelData.name || "")
                                    color: row.selected
                                        ? Theme.colors.launcherTextActive
                                        : Theme.colors.launcherText
                                    font.family: Theme.typography.sans
                                    font.pixelSize: Theme.typography.launcherTextSize
                                    font.weight: Theme.typography.weightMedium
                                    elide: Text.ElideRight
                                    maximumLineCount: 1
                                }

                                Text {
                                    Layout.fillWidth: true
                                    visible: text.length > 0
                                    text: String(row.modelData.genericName || row.modelData.comment || "")
                                    color: Theme.colors.launcherTextSecondary
                                    font.family: Theme.typography.sans
                                    font.pixelSize: Theme.typography.labelSize
                                    font.weight: Theme.typography.weightRegular
                                    elide: Text.ElideRight
                                    maximumLineCount: 1
                                }
                            }
                        }

                        MouseArea {
                            id: rowPointer
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.launch(row.modelData)
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: root.results.length === 0
                    text: root.query.length > 0 ? "Ничего не найдено" : "Приложения не найдены"
                    color: Theme.colors.launcherTextSecondary
                    font.family: Theme.typography.sans
                    font.pixelSize: Theme.typography.labelSize
                }
            }

            Divider {
                width: parent.width
                color: Theme.colors.launcherDivider
                opacity: 1
            }

            Item {
                id: footerRow
                width: panelLayout.width
                height: Theme.metrics.launcherFooterHeight

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.metrics.launcherFooterPadding
                    anchors.rightMargin: Theme.metrics.launcherFooterPadding
                    spacing: Theme.spacing.sm

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        text: "↑ ↓ Выбрать"
                        color: Theme.colors.launcherTextSecondary
                        font.family: Theme.typography.sans
                        font.pixelSize: Theme.typography.captionSize
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        text: "↵ Открыть · Esc Закрыть"
                        color: Theme.colors.launcherTextSecondary
                        font.family: Theme.typography.sans
                        font.pixelSize: Theme.typography.captionSize
                    }
                }
            }
        }
    }
}
