pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.DBusMenu
import "../../themes"
import "../../components"

Rectangle {
    id: root

    property var trayItem: null
    property point anchorPosition: Qt.point(0, 0)
    property real screenWidth: 0
    property real screenHeight: 0
    property real panelLeft: 0

    property var submenuEntry: null
    property real submenuAnchorY: 0
    property bool inSubmenu: false
    property int rootSelected: -1
    property int subSelected: -1

    signal closeRequested

    readonly property var menuRoot: trayItem && trayItem.hasMenu && trayItem.menu
        ? trayItem.menu : null
    readonly property var entries: menuOpener.children ? menuOpener.children.values : []
    readonly property var submenuEntries: submenuOpener.children ? submenuOpener.children.values : []
    readonly property bool hasEntries: entries.length > 0
    readonly property string headerTitle: {
        if (!trayItem) return "МЕНЮ"
        const value = String(trayItem.tooltipTitle || trayItem.title || trayItem.id || "Приложение")
        return value.replace(/\s+/g, " ").trim().toUpperCase()
    }

    width: 244
    height: layoutColumn.implicitHeight + Theme.spacing.xs * 2
    color: Theme.colors.surface
    border.width: 1
    border.color: Theme.colors.border
    radius: Theme.radii.control
    focus: visible

    x: {
        const margin = Theme.metrics.popupOffset
        const preferred = root.panelLeft - root.width - 6
        return Math.max(margin, Math.min(root.screenWidth - root.width - margin, preferred))
    }
    y: {
        const margin = Theme.metrics.popupOffset
        return Math.max(margin, Math.min(root.screenHeight - root.height - margin,
            root.anchorPosition.y - 18))
    }

    onVisibleChanged: {
        if (visible) {
            resetSelection()
            Qt.callLater(forceActiveFocus)
        } else {
            submenuEntry = null
            inSubmenu = false
        }
    }

    onTrayItemChanged: {
        submenuEntry = null
        inSubmenu = false
        rootSelected = -1
        subSelected = -1
    }

    onEntriesChanged: {
        rootSelected = firstSelectable(false)
        if (!hasEntries) {
            submenuEntry = null
            inSubmenu = false
        }
    }

    onSubmenuEntriesChanged: {
        if (submenuEntry !== null) {
            subSelected = firstSelectable(true)
            if (subSelected < 0) {
                submenuEntry = null
                inSubmenu = false
            }
        }
    }

    function isSelectable(entry: var): bool {
        return entry !== null && entry !== undefined && entry.isSeparator !== true && entry.enabled !== false
    }

    function firstSelectable(isSub: bool): int {
        const list = isSub ? submenuEntries : entries
        for (let index = 0; index < list.length; ++index) {
            if (isSelectable(list[index])) return index
        }
        return -1
    }

    function resetSelection(): void {
        submenuEntry = null
        inSubmenu = false
        rootSelected = firstSelectable(false)
        subSelected = -1
    }

    function rowHeight(entry: var): real {
        return entry !== null && entry !== undefined && entry.isSeparator === true ? 9 : 32
    }

    function rowAnchorY(index: int, isSub: bool): real {
        const list = isSub ? submenuEntries : entries
        const column = isSub ? submenuColumn : menuColumn
        let offset = 0
        for (let i = 0; i < index && i < list.length; ++i)
            offset += rowHeight(list[i]) + 1
        return column.mapToItem(null, 0, 0).y + offset
    }

    function openSubmenu(entry: var, index: int, isSub: bool, row: Item): void {
        if (!entry || !entry.hasChildren || entry.enabled === false) return
        root.submenuEntry = entry
        root.submenuAnchorY = row ? row.mapToItem(null, 0, 0).y : root.rowAnchorY(index, isSub)
    }

    function triggerEntry(entry: var): void {
        if (!entry || entry.isSeparator || entry.enabled === false || entry.hasChildren) return
        entry.triggered()
        root.closeRequested()
    }

    function handleRowClick(entry: var, index: int, isSub: bool, row: Item): void {
        if (!isSelectable(entry)) return
        if (!isSub) {
            root.rootSelected = index
            root.inSubmenu = false
            if (entry.hasChildren) {
                root.openSubmenu(entry, index, false, row)
                return
            }
        } else {
            root.subSelected = index
            root.inSubmenu = true
        }
        root.triggerEntry(entry)
    }

    function handleRowHover(entry: var, index: int, isSub: bool, row: Item, hovered: bool): void {
        if (!hovered || !isSelectable(entry)) return
        if (isSub) {
            root.inSubmenu = true
            root.subSelected = index
            return
        }
        root.inSubmenu = false
        root.rootSelected = index
        if (entry.hasChildren) root.openSubmenu(entry, index, false, row)
        else root.submenuEntry = null
    }

    function moveSelection(delta: int): void {
        const isSub = root.inSubmenu && root.submenuEntry !== null
        const list = isSub ? root.submenuEntries : root.entries
        if (list.length === 0) return
        let index = isSub ? root.subSelected : root.rootSelected
        if (index < 0) index = 0
        else index = (index + delta + list.length) % list.length
        for (let step = 0; step < list.length && !isSelectable(list[index]); ++step)
            index = (index + delta + list.length) % list.length
        if (!isSelectable(list[index])) return
        if (isSub) {
            root.subSelected = index
            root.inSubmenu = true
        } else {
            root.rootSelected = index
            root.inSubmenu = false
            const entry = list[index]
            if (entry.hasChildren) root.openSubmenu(entry, index, false, null)
            else root.submenuEntry = null
        }
    }

    function openKeyboardSubmenu(): void {
        if (root.inSubmenu) return
        const entry = root.entries[root.rootSelected]
        if (!isSelectable(entry) || !entry.hasChildren) return
        root.openSubmenu(entry, root.rootSelected, false, null)
        root.subSelected = root.firstSelectable(true)
        root.inSubmenu = root.subSelected >= 0
    }

    function activateSelected(): void {
        if (root.entries.length === 0) {
            if (root.trayItem) root.trayItem.activate()
            root.closeRequested()
            return
        }
        if (root.inSubmenu && root.submenuEntry !== null) {
            const entry = root.submenuEntries[root.subSelected]
            if (isSelectable(entry)) root.triggerEntry(entry)
            return
        }
        const entry = root.entries[root.rootSelected]
        if (!isSelectable(entry)) return
        if (entry.hasChildren) root.openKeyboardSubmenu()
        else root.triggerEntry(entry)
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Up) {
            root.moveSelection(-1)
            event.accepted = true
        } else if (event.key === Qt.Key_Down) {
            root.moveSelection(1)
            event.accepted = true
        } else if (event.key === Qt.Key_Right) {
            root.openKeyboardSubmenu()
            event.accepted = true
        } else if (event.key === Qt.Key_Left) {
            if (root.inSubmenu) {
                root.inSubmenu = false
                root.submenuEntry = null
            }
            event.accepted = true
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            root.activateSelected()
            event.accepted = true
        } else if (event.key === Qt.Key_Escape) {
            if (root.inSubmenu) {
                root.inSubmenu = false
                root.submenuEntry = null
            } else {
                root.closeRequested()
            }
            event.accepted = true
        }
    }

    QsMenuOpener {
        id: menuOpener
        menu: root.menuRoot
    }

    QsMenuOpener {
        id: submenuOpener
        menu: root.submenuEntry
    }

    MouseArea {
        anchors.fill: parent
        z: -1
        acceptedButtons: Qt.AllButtons
        onPressed: mouse => mouse.accepted = true
    }

    Column {
        id: layoutColumn
        x: Theme.spacing.xs
        y: Theme.spacing.xs
        width: parent.width - Theme.spacing.xs * 2
        spacing: Theme.spacing.sm

        Item {
            width: layoutColumn.width
            height: 20

            RowLayout {
                x: Theme.spacing.xs
                width: parent.width - Theme.spacing.xs * 2
                height: parent.height
                spacing: Theme.spacing.sm

                Item {
                    Layout.preferredWidth: 30
                    Layout.preferredHeight: 18
                    Layout.alignment: Qt.AlignVCenter

                    TrayIcon {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        trayItem: root.trayItem
                        size: 16
                    }
                }

                Text {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    text: root.headerTitle
                    color: Theme.colors.ink
                    font.family: Theme.typography.mono
                    font.pixelSize: Theme.typography.captionSize
                    font.weight: Theme.typography.weightSemiBold
                    font.letterSpacing: 1.0
                    elide: Text.ElideRight
                }
            }
        }

        Column {
            id: menuColumn
            width: parent.width
            spacing: 1

            Repeater {
                model: root.entries

                MenuEntryRow {
                    required property var modelData
                    required property int index
                    width: menuColumn.width
                    entry: modelData
                    entryIndex: index
                    isSubmenu: false
                }
            }

            Rectangle {
                visible: !root.hasEntries
                width: menuColumn.width
                height: 32
                radius: 2
                color: fallbackPointer.containsMouse ? Theme.colors.hover : "transparent"

                MouseArea {
                    id: fallbackPointer
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.trayItem) root.trayItem.activate()
                        root.closeRequested()
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.spacing.xs
                    anchors.rightMargin: Theme.spacing.xs
                    spacing: Theme.spacing.sm

                    Text {
                        text: "[ ]"
                        color: Theme.colors.inkFaint
                        font.family: Theme.typography.mono
                        font.pixelSize: Theme.typography.labelSize
                    }

                    Text {
                        Layout.fillWidth: true
                        text: "Открыть"
                        color: Theme.colors.inkMuted
                        font.family: Theme.typography.mono
                        font.pixelSize: Theme.typography.labelSize
                    }
                }
            }
        }
    }

    Rectangle {
        id: submenuPanel
        visible: root.submenuEntry !== null
        z: 2
        width: root.width
        height: submenuColumn.implicitHeight + Theme.spacing.xs * 2
        color: Theme.colors.surface
        border.width: 1
        border.color: Theme.colors.border
        radius: Theme.radii.control

        readonly property real desiredX: {
            const margin = Theme.metrics.popupOffset
            const leftX = root.x - root.width - 4
            const x = leftX >= margin ? leftX : root.x + root.width + 4
            return Math.max(margin, Math.min(root.screenWidth - root.width - margin, x))
        }
        x: desiredX - root.x
        y: {
            const margin = Theme.metrics.popupOffset
            const desiredY = Math.max(margin, Math.min(root.screenHeight - height - margin,
                root.submenuAnchorY - 4))
            return desiredY - root.y
        }

        MouseArea {
            anchors.fill: parent
            z: -1
            acceptedButtons: Qt.AllButtons
            onPressed: mouse => mouse.accepted = true
        }

        Column {
            id: submenuColumn
            x: Theme.spacing.xs
            y: Theme.spacing.xs
            width: parent.width - Theme.spacing.xs * 2
            spacing: 1

            Repeater {
                model: root.submenuEntries

                MenuEntryRow {
                    required property var modelData
                    required property int index
                    width: submenuColumn.width
                    entry: modelData
                    entryIndex: index
                    isSubmenu: true
                }
            }
        }
    }

    component MenuEntryRow: Rectangle {
        id: row

        property var entry: null
        property int entryIndex: 0
        property bool isSubmenu: false

        readonly property bool separator: entry !== null && entry !== undefined && entry.isSeparator === true
        readonly property bool enabledEntry: !separator && entry !== null && entry !== undefined && entry.enabled !== false
        readonly property bool hovered: entryPointer.containsMouse
        readonly property bool checked: entry !== null && entry !== undefined
            && (entry.checkState === Qt.Checked || entry.checkState === Qt.PartiallyChecked)
        readonly property bool selected: !separator && enabledEntry && (row.isSubmenu
            ? (root.inSubmenu && root.subSelected === row.entryIndex)
            : (root.rootSelected === row.entryIndex
                && (!root.inSubmenu || (root.submenuEntry !== null
                    && root.submenuEntry === row.entry && row.entry.hasChildren === true))))
        readonly property string entryText: entry && entry.text
            ? String(entry.text).replace(/&/g, "") : ""
        readonly property string marker: selected || checked ? "[–]" : "[ ]"

        height: separator ? 9 : 32
        radius: 2
        color: !separator && (selected || hovered)
            ? Qt.alpha(Theme.colors.hover, Theme.opacity.menuRowHighlight)
            : "transparent"

        Rectangle {
            visible: row.separator
            anchors.verticalCenter: parent.verticalCenter
            x: Theme.spacing.xs
            width: parent.width - Theme.spacing.xs * 2
            height: 1
            color: Theme.colors.border
        }

        MouseArea {
            id: entryPointer
            anchors.fill: parent
            hoverEnabled: true
            enabled: row.enabledEntry
            cursorShape: row.enabledEntry && !row.separator ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: root.handleRowClick(row.entry, row.entryIndex, row.isSubmenu, row)
        }

        HoverHandler {
            onHoveredChanged: root.handleRowHover(row.entry, row.entryIndex, row.isSubmenu, row, hovered)
        }

        RowLayout {
            visible: !row.separator
            anchors.fill: parent
            anchors.leftMargin: Theme.spacing.xs
            anchors.rightMargin: Theme.spacing.xs
            spacing: Theme.spacing.sm

            Text {
                Layout.preferredWidth: 30
                text: row.marker
                color: row.selected || row.checked || row.hovered
                    ? Theme.colors.ink : Theme.colors.inkFaint
                font.family: Theme.typography.mono
                font.pixelSize: Theme.typography.labelSize
                font.weight: row.selected || row.hovered
                    ? Theme.typography.weightMedium : Theme.typography.weightRegular
            }

            Text {
                Layout.fillWidth: true
                text: row.entryText
                color: !row.enabledEntry ? Theme.colors.inkFaint
                    : (row.selected || row.hovered || row.checked
                        ? Theme.colors.ink : Theme.colors.inkMuted)
                font.family: Theme.typography.mono
                font.pixelSize: Theme.typography.labelSize
                font.weight: row.selected || row.hovered
                    ? Theme.typography.weightMedium : Theme.typography.weightRegular
                elide: Text.ElideRight
            }

            Icon {
                Layout.alignment: Qt.AlignVCenter
                visible: row.entry !== null && row.entry !== undefined && row.entry.hasChildren === true
                name: "chevron-right"
                color: Theme.colors.inkFaint
                size: 12
            }
        }
    }
}
