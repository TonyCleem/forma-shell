pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "../../themes"
import "../../components"

ColumnLayout {
    id: root

    required property var weather
    required property var geocoding

    property string manualInput: ""
    property bool manualChosen: false
    property int suggestionIndex: 0

    signal focusResetRequested

    readonly property bool isIpMode: weather !== null && weather.locationMode === "ip"
    readonly property bool isManualMode: weather !== null && weather.locationMode === "manual"
    readonly property string trimmedInput: manualInput.trim()
    readonly property var suggestions: geocoding !== null ? geocoding.results : []
    readonly property bool suggestionsOpen: manualChosen && trimmedInput.length >= 2
        && geocoding !== null
        && (geocoding.loading || geocoding.results.length > 0
            || geocoding.completedQuery.length > 0 || geocoding.errorText.length > 0)
    readonly property string currentLocation: {
        if (!weather) return "Локация недоступна"
        if (weather.locationMode === "manual")
            return weather.locationLabel || weather.locationQuery || "Вручную"
        return weather.resolvedLocation.length > 0
            ? "По IP · " + weather.resolvedLocation : "Определение по IP"
    }
    readonly property string statusText: {
        if (!weather) return "Погода недоступна"
        if (root.manualChosen && !root.isManualMode) return "Введите город и выберите вариант из списка"
        if (weather.loading) return "Обновление…"
        if (weather.available) return weather.condition
        return weather.errorText.length > 0 ? weather.errorText : "Данные недоступны"
    }

    spacing: Theme.spacing.md

    function acceptInput(): void {
        const value = trimmedInput
        if (value.length === 0) {
            manualField.forceInputFocus()
            return
        }
        if (suggestionsOpen && suggestions.length > 0) {
            const index = Math.max(0, Math.min(suggestions.length - 1, suggestionIndex))
            applySuggestion(suggestions[index])
        } else {
            applyManualLocation()
        }
    }

    function applyManualLocation(): void {
        if (!weather) return
        const value = trimmedInput
        if (value.length === 0) {
            manualField.forceInputFocus()
            return
        }
        manualChosen = true
        suggestionIndex = 0
        if (geocoding) geocoding.reset()
        weather.setManualLocation(value, value)
    }

    function applySuggestion(suggestion: var): void {
        if (!suggestion || !weather) return
        manualChosen = true
        manualInput = suggestion.label
        suggestionIndex = 0
        if (geocoding) geocoding.reset()
        weather.setManualLocation(suggestion.coordinates, suggestion.label)
    }

    function moveSuggestion(delta: int): void {
        if (!suggestionsOpen || suggestions.length === 0) return
        suggestionIndex = (suggestionIndex + delta + suggestions.length) % suggestions.length
    }

    function chooseManual(): void {
        manualChosen = true
        Qt.callLater(manualField.forceInputFocus)
    }

    function chooseIp(): void {
        manualChosen = false
        suggestionIndex = 0
        if (geocoding) geocoding.reset()
        if (weather) weather.setLocationByIp()
    }

    Component.onCompleted: {
        if (geocoding) geocoding.reset()
        manualChosen = weather !== null && weather.locationMode === "manual"
        if (manualChosen && weather)
            manualInput = weather.locationLabel || weather.locationQuery
    }

    Component.onDestruction: {
        if (geocoding) geocoding.reset()
    }

    Connections {
        target: root.geocoding
        function onResultsChanged(): void { root.suggestionIndex = 0 }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm

        Icon {
            Layout.alignment: Qt.AlignVCenter
            name: root.weather && root.weather.available ? root.weather.icon : "cloud"
            color: root.weather && root.weather.available ? Theme.colors.ink : Theme.colors.inkMuted
            size: Theme.metrics.controlIconSize
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1

            Text {
                Layout.fillWidth: true
                text: root.currentLocation
                color: Theme.colors.ink
                font.family: Theme.typography.sans
                font.pixelSize: Theme.typography.labelSize
                font.weight: Theme.typography.weightMedium
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                text: root.statusText
                color: root.weather && root.weather.errorText.length > 0
                    ? Theme.colors.danger : Theme.colors.inkMuted
                font.family: Theme.typography.sans
                font.pixelSize: Theme.typography.captionSize
                elide: Text.ElideRight
            }
        }

        Text {
            Layout.alignment: Qt.AlignVCenter
            text: root.weather && root.weather.available ? root.weather.temperature : "—"
            color: root.weather && root.weather.available ? Theme.colors.ink : Theme.colors.inkMuted
            font.family: Theme.typography.mono
            font.pixelSize: Theme.typography.timeSize
            font.weight: Theme.typography.weightMedium
        }
    }

    Divider { Layout.fillWidth: true }

    Text {
        Layout.fillWidth: true
        text: "Локация"
        color: Theme.colors.inkFaint
        font.family: Theme.typography.sans
        font.pixelSize: Theme.typography.captionSize
        font.weight: Theme.typography.weightMedium
    }

    Rectangle {
        id: ipOption
        Layout.fillWidth: true
        implicitHeight: 42
        radius: Theme.radii.item
        color: !root.manualChosen ? Theme.colors.selected
            : ipPointer.containsMouse ? Theme.colors.hover
            : "transparent"
        border.width: activeFocus ? 1 : 0
        border.color: Theme.colors.focus
        activeFocusOnTab: true

        Accessible.role: Accessible.Button
        Accessible.name: "Определять локацию по IP"
        Accessible.description: !root.manualChosen ? "Выбрано" : ""
        Accessible.onPressAction: root.chooseIp()

        MouseArea {
            id: ipPointer
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.chooseIp()
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.spacing.md
            anchors.rightMargin: Theme.spacing.sm
            spacing: Theme.spacing.sm

            SelectionMark {
                Layout.alignment: Qt.AlignVCenter
                selected: !root.manualChosen
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    Layout.fillWidth: true
                    text: "По IP"
                    color: Theme.colors.ink
                    font.family: Theme.typography.sans
                    font.pixelSize: Theme.typography.labelSize
                    font.weight: !root.manualChosen ? Theme.typography.weightMedium : Theme.typography.weightRegular
                }

                Text {
                    Layout.fillWidth: true
                    text: "Автоматически определить местоположение"
                    color: Theme.colors.inkMuted
                    font.family: Theme.typography.sans
                    font.pixelSize: Theme.typography.captionSize
                    elide: Text.ElideRight
                }
            }
        }

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                root.chooseIp()
                event.accepted = true
            }
        }
    }

    Rectangle {
        id: manualOption
        Layout.fillWidth: true
        implicitHeight: 42
        radius: Theme.radii.item
        color: root.manualChosen ? Theme.colors.selected
            : manualPointer.containsMouse ? Theme.colors.hover
            : "transparent"
        border.width: activeFocus ? 1 : 0
        border.color: Theme.colors.focus
        activeFocusOnTab: true

        Accessible.role: Accessible.Button
        Accessible.name: "Указать локацию вручную"
        Accessible.description: root.manualChosen ? "Выбрано" : ""
        Accessible.onPressAction: root.chooseManual()

        MouseArea {
            id: manualPointer
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.chooseManual()
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.spacing.md
            anchors.rightMargin: Theme.spacing.sm
            spacing: Theme.spacing.sm

            SelectionMark {
                Layout.alignment: Qt.AlignVCenter
                selected: root.manualChosen
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    Layout.fillWidth: true
                    text: "Вручную"
                    color: Theme.colors.ink
                    font.family: Theme.typography.sans
                    font.pixelSize: Theme.typography.labelSize
                    font.weight: root.manualChosen ? Theme.typography.weightMedium : Theme.typography.weightRegular
                }

                Text {
                    Layout.fillWidth: true
                    text: "Указать город, регион или координаты"
                    color: Theme.colors.inkMuted
                    font.family: Theme.typography.sans
                    font.pixelSize: Theme.typography.captionSize
                    elide: Text.ElideRight
                }
            }
        }

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                root.chooseManual()
                event.accepted = true
            }
        }
    }

    Item {
        id: manualInputArea
        Layout.fillWidth: true
        implicitHeight: manualRow.implicitHeight

        RowLayout {
            id: manualRow
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            spacing: Theme.spacing.xs

            FormTextField {
                id: manualField
                Layout.fillWidth: true
                placeholderText: "Город, регион или координаты"
                text: root.manualInput
                onFocused: root.manualChosen = true
                onTextEdited: value => {
                    root.manualChosen = true
                    root.manualInput = value
                    root.suggestionIndex = 0
                    if (root.geocoding) root.geocoding.search(value)
                }
                onAccepted: root.acceptInput()
                onUpPressed: root.moveSuggestion(-1)
                onDownPressed: root.moveSuggestion(1)
                onCancelled: {
                    root.manualChosen = root.weather !== null && root.weather.locationMode === "manual"
                    root.manualInput = root.manualChosen && root.weather
                        ? (root.weather.locationLabel || root.weather.locationQuery) : ""
                    root.suggestionIndex = 0
                    if (root.geocoding) root.geocoding.reset()
                    root.focusResetRequested()
                }
            }

            TextButton {
                Layout.alignment: Qt.AlignVCenter
                primary: true
                text: "Применить"
                enabled: root.manualInput.trim().length > 0
                onClicked: root.acceptInput()
            }
        }

        Rectangle {
            id: suggestionPopup
            visible: root.suggestionsOpen
            z: 50
            x: 0
            y: manualRow.height + Theme.spacing.xs
            width: manualField.width
            height: suggestionContent.implicitHeight + Theme.spacing.xs * 2
            color: Theme.colors.surfaceRaised
            border.width: 1
            border.color: Theme.colors.borderStrong
            radius: Theme.radii.control

            Column {
                id: suggestionContent
                x: Theme.spacing.xs
                y: Theme.spacing.xs
                width: parent.width - Theme.spacing.xs * 2
                spacing: 1

                Text {
                    visible: root.geocoding !== null && root.geocoding.loading
                        && root.geocoding.results.length === 0
                    width: parent.width
                    height: visible ? 34 : 0
                    verticalAlignment: Text.AlignVCenter
                    leftPadding: Theme.spacing.sm
                    text: "Поиск мест…"
                    color: Theme.colors.inkMuted
                    font.family: Theme.typography.sans
                    font.pixelSize: Theme.typography.captionSize
                }

                Repeater {
                    model: root.geocoding !== null ? root.geocoding.results : []

                    Rectangle {
                        id: suggestionRow
                        required property var modelData
                        required property int index

                        readonly property bool selected: index === root.suggestionIndex
                        readonly property bool hovered: suggestionPointer.containsMouse

                        width: suggestionContent.width
                        height: 38
                        radius: Theme.radii.item
                        color: selected ? Theme.colors.selected
                            : hovered ? Theme.colors.hover
                            : "transparent"

                        Accessible.role: Accessible.Button
                        Accessible.name: String(modelData.label || modelData.name || "")
                        Accessible.onPressAction: root.applySuggestion(modelData)

                        MouseArea {
                            id: suggestionPointer
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.applySuggestion(suggestionRow.modelData)
                        }

                        HoverHandler {
                            onHoveredChanged: {
                                if (hovered) root.suggestionIndex = suggestionRow.index
                            }
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Theme.spacing.sm
                            anchors.rightMargin: Theme.spacing.sm
                            spacing: Theme.spacing.sm

                            Icon {
                                Layout.alignment: Qt.AlignVCenter
                                name: "map-pin"
                                color: suggestionRow.selected ? Theme.colors.ink : Theme.colors.inkMuted
                                size: Theme.metrics.smallIconSize
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1

                                Text {
                                    Layout.fillWidth: true
                                    text: String(suggestionRow.modelData.name || suggestionRow.modelData.label || "")
                                    color: Theme.colors.ink
                                    font.family: Theme.typography.sans
                                    font.pixelSize: Theme.typography.labelSize
                                    font.weight: suggestionRow.selected
                                        ? Theme.typography.weightMedium : Theme.typography.weightRegular
                                    elide: Text.ElideRight
                                }

                                Text {
                                    Layout.fillWidth: true
                                    visible: text.length > 0
                                    text: String(suggestionRow.modelData.detail || "")
                                    color: Theme.colors.inkMuted
                                    font.family: Theme.typography.sans
                                    font.pixelSize: Theme.typography.captionSize
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }
                }

                Text {
                    visible: root.geocoding !== null && !root.geocoding.loading
                        && root.geocoding.results.length === 0
                        && (root.geocoding.errorText.length > 0 || root.geocoding.completedQuery.length > 0)
                    width: parent.width
                    height: visible ? 34 : 0
                    verticalAlignment: Text.AlignVCenter
                    leftPadding: Theme.spacing.sm
                    text: root.geocoding && root.geocoding.errorText.length > 0
                        ? root.geocoding.errorText : "Ничего не найдено"
                    color: root.geocoding && root.geocoding.errorText.length > 0
                        ? Theme.colors.danger : Theme.colors.inkMuted
                    font.family: Theme.typography.sans
                    font.pixelSize: Theme.typography.captionSize
                    elide: Text.ElideRight
                }
            }
        }
    }

    component SelectionMark: Item {
        property bool selected: false
        implicitWidth: 14
        implicitHeight: 14

        Rectangle {
            anchors.fill: parent
            radius: 2
            color: parent.selected ? Theme.colors.accent : "transparent"
            border.width: 1
            border.color: parent.selected ? Theme.colors.accent : Theme.colors.borderStrong
        }

        Icon {
            anchors.centerIn: parent
            visible: parent.selected
            name: "check"
            color: Theme.colors.accentInk
            size: 10
        }
    }
}
