import QtQuick
import "../themes"
import "Notifications.js" as Notifications

// One active notification. Keeps the native Quickshell notification alive,
// tracks its expiry timeout and owns interaction hold reasons (hover/reply).
QtObject {
    id: root

    property var owner: null
    property var nativeNotification: null
    property string key: ""
    property string kind: "standard"
    property string filePath: ""
    property string screenName: ""
    property bool local: false
    property real timeoutOverride: -1
    property real receivedAt: Date.now()
    property int revision: 0
    property bool critical: false
    property int resolvedTimeoutMs: -1
    property real remainingMs: -1
    property real deadline: 0
    property bool timerActive: false
    property int holdCount: 0
    property var holdReasons: ({})
    property bool replyOpen: false
    property string replyDraft: ""
    property bool updateQueued: false
    property bool closedNotified: false

    readonly property bool paused: root.holdCount > 0
    readonly property bool hasTimeout: root.resolvedTimeoutMs > 0

    function start(): void {
        root.holdCount = 0
        root.holdReasons = ({})
        root.replyOpen = false
        root.replyDraft = ""
        root.closedNotified = false
        root.receivedAt = Date.now()
        root.critical = root.local ? false : root.isNativeCritical()
        root.resolvedTimeoutMs = root.resolveTimeout()
        root.remainingMs = root.resolvedTimeoutMs
        root.deadline = 0
        root.timerActive = false
        if (root.resolvedTimeoutMs > 0) root.startTimer()
    }

    function isNativeCritical(): bool {
        if (!root.nativeNotification) return false
        return Number(root.nativeNotification.urgency) === 2
    }

    function resolveTimeout(): real {
        if (root.local) {
            const override = Number(root.timeoutOverride)
            if (Number.isFinite(override) && override > 0) return override
            if (override === 0) return -1
            const fallback = Number(Theme.notifications.timeouts.screenshot)
            return Number.isFinite(fallback) && fallback > 0 ? fallback : -1
        }
        if (!root.nativeNotification) return -1
        return Notifications.resolveTimeoutMs(
            Number(root.nativeNotification.urgency),
            Number(root.nativeNotification.expireTimeout),
            Theme.notifications.timeouts)
    }

    function resetTimeout(): void {
        const held = root.holdCount > 0
        if (root.timerActive || expiryTimer.running) root.stopTimer()
        root.resolvedTimeoutMs = root.resolveTimeout()
        root.remainingMs = root.resolvedTimeoutMs
        root.deadline = 0
        root.timerActive = false
        if (root.resolvedTimeoutMs > 0 && !held) root.startTimer()
    }

    function startTimer(): void {
        if (root.closedNotified || !(root.remainingMs > 0)) return
        expiryTimer.interval = Math.max(1, Math.ceil(root.remainingMs))
        root.deadline = Date.now() + root.remainingMs
        root.timerActive = true
        expiryTimer.restart()
    }

    function stopTimer(): real {
        if (!root.timerActive && !expiryTimer.running) return Math.max(0, root.remainingMs)
        expiryTimer.stop()
        root.timerActive = false
        const left = root.deadline > 0
            ? Math.max(0, root.deadline - Date.now())
            : Math.max(0, root.remainingMs)
        root.deadline = 0
        return left
    }

    function pause(reason: string): void {
        if (!reason || root.holdReasons[reason] === true) return
        const wasUnheld = root.holdCount === 0
        root.holdReasons[reason] = true
        root.holdCount += 1
        if (wasUnheld && (root.timerActive || expiryTimer.running))
            root.remainingMs = root.stopTimer()
    }

    function resume(reason: string): void {
        if (!reason || root.holdReasons[reason] !== true) return
        delete root.holdReasons[reason]
        root.holdCount = Math.max(0, root.holdCount - 1)
        if (root.holdCount === 0 && root.resolvedTimeoutMs > 0
            && root.remainingMs > 0 && !root.closedNotified) {
            root.startTimer()
        }
    }

    function remainingNow(): real {
        if (root.timerActive && root.deadline > 0)
            return Math.max(0, root.deadline - Date.now())
        return Math.max(0, root.remainingMs)
    }

    function dismiss(): void {
        if (root.closedNotified) return
        if (root.nativeNotification) root.nativeNotification.dismiss()
        else root.closeLocal("dismissed")
    }

    function expire(): void {
        if (root.closedNotified) return
        if (root.nativeNotification) root.nativeNotification.expire()
        else root.closeLocal("expired")
    }

    function closeLocal(reason: string): void {
        if (root.closedNotified) return
        root.closedNotified = true
        root.stopTimer()
        if (root.owner && root.owner.handleEntryClosed)
            root.owner.handleEntryClosed(root, reason)
    }

    function handleNativeClosed(reason: var): void {
        if (root.closedNotified) return
        root.closedNotified = true
        root.stopTimer()
        if (root.owner && root.owner.handleEntryClosed)
            root.owner.handleEntryClosed(root, reason)
    }

    function handleTimeout(): void {
        root.timerActive = false
        root.deadline = 0
        root.remainingMs = 0
        if (root.closedNotified || root.holdCount > 0) return
        if (root.nativeNotification) root.nativeNotification.expire()
        else root.closeLocal("expired")
    }

    function queueNativeUpdate(): void {
        if (root.updateQueued || root.closedNotified) return
        root.updateQueued = true
        Qt.callLater(root.applyNativeUpdate)
    }

    function applyNativeUpdate(): void {
        root.updateQueued = false
        if (root.closedNotified || !root.nativeNotification) return
        root.critical = root.isNativeCritical()
        root.receivedAt = Date.now()
        root.revision += 1
        root.resetTimeout()
        if (root.owner && root.owner.handleEntryUpdated)
            root.owner.handleEntryUpdated(root)
    }

    function dispose(): void {
        root.stopTimer()
        root.holdCount = 0
        root.holdReasons = ({})
        root.owner = null
    }

    property Timer expiryTimer: Timer {
        id: expiryTimer
        interval: 1000
        repeat: false
        onTriggered: root.handleTimeout()
    }

    property Connections nativeConnections: Connections {
        target: root.nativeNotification
        enabled: root.nativeNotification !== null

        function onClosed(reason) { root.handleNativeClosed(reason) }
        function onExpireTimeoutChanged() { root.queueNativeUpdate() }
        function onAppNameChanged() { root.queueNativeUpdate() }
        function onAppIconChanged() { root.queueNativeUpdate() }
        function onSummaryChanged() { root.queueNativeUpdate() }
        function onBodyChanged() { root.queueNativeUpdate() }
        function onUrgencyChanged() { root.queueNativeUpdate() }
        function onActionsChanged() { root.queueNativeUpdate() }
        function onHasActionIconsChanged() { root.queueNativeUpdate() }
        function onResidentChanged() { root.queueNativeUpdate() }
        function onTransientChanged() { root.queueNativeUpdate() }
        function onDesktopEntryChanged() { root.queueNativeUpdate() }
        function onImageChanged() { root.queueNativeUpdate() }
        function onHasInlineReplyChanged() { root.queueNativeUpdate() }
        function onInlineReplyPlaceholderChanged() { root.queueNativeUpdate() }
        function onHintsChanged() { root.queueNativeUpdate() }
    }
}
