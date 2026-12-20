import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import "../themes"
import "../core"
import "../core/Notifications.js" as Notifications

Scope {
    id: root

    property var umbriel: null
    property var entries: []
    property string replyKey: ""
    property string replyScreenName: ""
    property int localSequence: 0

    readonly property bool enabled: Theme.notifications.enabled !== false

    NotificationServer {
        id: server

        keepOnReload: true
        persistenceSupported: false
        bodySupported: true
        bodyMarkupSupported: false
        bodyHyperlinksSupported: false
        bodyImagesSupported: false
        actionsSupported: true
        actionIconsSupported: false
        imageSupported: true
        inlineReplySupported: true

        onNotification: notification => root.handleNotification(notification)
    }

    Component {
        id: entryComponent

        NotificationEntry {}
    }

    function targetScreenName(): string {
        const focused = root.umbriel ? String(root.umbriel.focusedOutputName || "") : ""
        if (focused.length > 0) return focused
        const screens = Quickshell.screens ?? []
        return screens.length > 0 ? String(screens[0].name ?? "") : ""
    }

    function entriesForScreen(screenName: string): var {
        const result = []
        for (let index = 0; index < root.entries.length; ++index) {
            const entry = root.entries[index]
            if (entry.screenName === screenName) result.push(entry)
        }
        return result
    }

    function entryForKey(key: string): var {
        for (let index = 0; index < root.entries.length; ++index) {
            if (root.entries[index].key === key) return root.entries[index]
        }
        return null
    }

    function handleNotification(notification: var): void {
        if (!notification) return
        if (!root.enabled) {
            notification.tracked = false
            return
        }
        notification.tracked = true

        const existing = root.entries.find(entry => entry.nativeNotification
            && entry.nativeNotification.id === notification.id)
        if (existing) {
            existing.queueNativeUpdate()
            return
        }

        const entry = entryComponent.createObject(root, {
            owner: root,
            nativeNotification: notification,
            key: "n:" + notification.id,
            kind: "standard",
            screenName: root.targetScreenName(),
            local: false
        })
        if (!entry) return
        entry.start()
        root.entries = [entry].concat(root.entries)
        root.enforceLimit(entry.screenName)
    }

    function handleEntryClosed(entry: var, reason: var): void {
        if (!entry) return
        const index = root.entries.indexOf(entry)
        if (index < 0) return

        if (entry.replyOpen) {
            entry.replyOpen = false
            entry.resume("reply")
        }
        if (root.replyKey === entry.key) root.clearReplyState()

        const next = root.entries.slice()
        next.splice(index, 1)
        root.entries = next
        entry.dispose()
        entry.destroy()
    }

    function handleEntryUpdated(entry: var): void {
        if (!entry) return
        if (entry.replyOpen && entry.nativeNotification
            && !entry.nativeNotification.hasInlineReply) {
            root.endReply(entry)
        }
    }

    function clearReplyState(): void {
        root.replyKey = ""
        root.replyScreenName = ""
    }

    function hold(entry: var, reason: string): void {
        if (entry) entry.pause(reason)
    }

    function release(entry: var, reason: string): void {
        if (entry) entry.resume(reason)
    }

    function dismissEntry(entry: var): void {
        if (entry) entry.dismiss()
    }

    function invokeDefault(entry: var): void {
        if (!entry || !entry.nativeNotification) return
        const action = Notifications.defaultAction(entry.nativeNotification)
        if (action) action.invoke()
    }

    function invokeAction(entry: var, action: var): void {
        if (!entry || !entry.nativeNotification || !action) return
        action.invoke()
    }

    function beginReply(entry: var): void {
        if (!entry || !entry.nativeNotification) return
        if (entry.nativeNotification.hasInlineReply !== true) return
        if (root.replyKey.length > 0 && root.replyKey !== entry.key) {
            const previous = root.entryForKey(root.replyKey)
            if (previous) root.endReply(previous)
            else root.clearReplyState()
        }
        entry.replyOpen = true
        entry.pause("reply")
        root.replyKey = entry.key
        root.replyScreenName = entry.screenName
    }

    function endReply(entry: var): void {
        if (!entry) return
        if (entry.replyOpen) {
            entry.replyOpen = false
            entry.replyDraft = ""
            entry.resume("reply")
        }
        if (root.replyKey === entry.key) root.clearReplyState()
    }

    function sendReply(entry: var, text: string): void {
        if (!entry || !entry.nativeNotification) return
        if (entry.nativeNotification.hasInlineReply !== true) return
        const value = String(text || "")
        if (value.trim().length === 0) return
        root.endReply(entry)
        if (root.entries.indexOf(entry) < 0) return
        entry.nativeNotification.sendInlineReply(value)
    }

    function notifyScreenshot(filePath: string): void {
        if (!root.enabled) return
        const path = String(filePath || "")
        if (path.length === 0) return

        const existing = root.entries.find(entry => entry.kind === "screenshot"
            && entry.filePath === path)
        if (existing) {
            existing.receivedAt = Date.now()
            existing.revision += 1
            existing.resetTimeout()
            return
        }

        const entry = entryComponent.createObject(root, {
            owner: root,
            nativeNotification: null,
            key: "s:" + (++root.localSequence),
            kind: "screenshot",
            filePath: path,
            screenName: root.targetScreenName(),
            local: true,
            timeoutOverride: Number(Theme.notifications.timeouts.screenshot)
        })
        if (!entry) return
        entry.start()
        root.entries = [entry].concat(root.entries)
        root.enforceLimit(entry.screenName)
    }

    function dismissScreenshotForPath(filePath: string): void {
        const matches = root.entries.filter(entry => entry.kind === "screenshot"
            && entry.filePath === filePath)
        for (let index = 0; index < matches.length; ++index) {
            const entry = matches[index]
            if (root.entries.indexOf(entry) >= 0) entry.closeLocal("dismissed")
        }
    }

    function enforceLimit(screenName: string): void {
        const limit = Math.max(1, Number(Theme.notifications.maxVisible) || 4)
        let guard = root.entries.length + 2
        while (guard-- > 0) {
            const list = root.entries.filter(entry => entry.screenName === screenName)
            if (list.length <= limit) break
            let victim = null
            for (let index = list.length - 1; index >= 0; --index) {
                if (!list[index].critical) {
                    victim = list[index]
                    break
                }
            }
            if (!victim) break
            victim.expire()
            if (root.entries.indexOf(victim) >= 0)
                root.handleEntryClosed(victim, "expired")
        }
    }

    function urgencyNameFor(notification: var): string {
        if (!notification) return "Normal"
        if (notification.urgency === NotificationUrgency.Low) return "Low"
        if (notification.urgency === NotificationUrgency.Critical) return "Critical"
        return "Normal"
    }

    function statusReport(): var {
        return {
            enabled: root.enabled,
            count: root.entries.length,
            replyKey: root.replyKey,
            replyScreen: root.replyScreenName,
            capabilities: {
                body: server.bodySupported,
                actions: server.actionsSupported,
                image: server.imageSupported,
                inlineReply: server.inlineReplySupported,
                keepOnReload: server.keepOnReload
            },
            items: root.entries.map(entry => {
                const notification = entry.nativeNotification
                return {
                    key: entry.key,
                    kind: entry.kind,
                    screen: entry.screenName,
                    local: entry.local,
                    urgency: notification ? Number(notification.urgency) : 1,
                    urgencyName: root.urgencyNameFor(notification),
                    appName: notification ? String(notification.appName ?? "") : "",
                    appIcon: notification ? String(notification.appIcon ?? "") : "",
                    desktopEntry: notification ? String(notification.desktopEntry ?? "") : "",
                    summary: notification ? String(notification.summary ?? "") : "",
                    body: notification ? String(notification.body ?? "") : "",
                    image: notification ? String(notification.image ?? "") : "",
                    hasInlineReply: notification ? notification.hasInlineReply === true : false,
                    inlineReplyPlaceholder: notification
                        ? String(notification.inlineReplyPlaceholder ?? "") : "",
                    actions: notification ? (notification.actions ?? []).map(action => ({
                        identifier: String(action.identifier ?? ""),
                        text: String(action.text ?? "")
                    })) : [],
                    expireTimeoutMs: notification ? Number(notification.expireTimeout) : null,
                    resolvedTimeoutMs: entry.resolvedTimeoutMs,
                    remainingMs: entry.remainingNow(),
                    remainingAt: Date.now(),
                    paused: entry.paused,
                    replyOpen: entry.replyOpen,
                    replyDraft: entry.replyDraft,
                    filePath: entry.filePath,
                    receivedAt: entry.receivedAt
                }
            })
        }
    }
}
