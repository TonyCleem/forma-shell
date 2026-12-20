import QtQuick
import Quickshell
import Quickshell.Services.SystemTray

Scope {
    id: root

    readonly property var items: SystemTray.items.values.filter(item => item.status !== Status.Passive)
    readonly property int count: items.length

    function itemLabel(item: var): string {
        if (!item) return ""
        const value = String(item.tooltipTitle || item.title || item.id || "Приложение")
        return value.replace(/\s+/g, " ").trim()
    }

    function itemDescription(item: var): string {
        if (!item) return ""
        const value = String(item.tooltipDescription || item.title || item.id || "")
        return value.replace(/\s+/g, " ").trim()
    }

    function needsAttention(item: var): bool {
        return item !== null && item.status === Status.NeedsAttention
    }

    function activate(item: var): void {
        if (item) item.activate()
    }
}
