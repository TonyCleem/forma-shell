import QtQuick
import QtTest
import "core"

TestCase {
    id: testCase
    name: "NotificationEntry"
    when: windowShown

    QtObject {
        id: owner
        property var closedEntry: null
        property var closedReason: null
        property int closedCount: 0
        property int updateCount: 0

        function handleEntryClosed(entry, reason) {
            closedEntry = entry
            closedReason = reason
            closedCount += 1
        }
        function handleEntryUpdated(entry) {
            updateCount += 1
        }
    }

    Component {
        id: nativeComponent
        QtObject {
            property int urgency: 0
            property real expireTimeout: -1
            property bool hasInlineReply: false
            signal closed(var reason)
            signal appNameChanged()
            signal appIconChanged()
            signal summaryChanged()
            signal bodyChanged()
            signal actionsChanged()
            signal hasActionIconsChanged()
            signal residentChanged()
            signal transientChanged()
            signal desktopEntryChanged()
            signal imageChanged()
            signal inlineReplyPlaceholderChanged()
            signal hintsChanged()
            function expire() { closed(1) }
            function dismiss() { closed(2) }
        }
    }

    Component {
        id: entryComponent
        NotificationEntry {}
    }

    function makeNative(urgency, timeout) {
        const nativeObject = nativeComponent.createObject(testCase, {
            urgency: urgency,
            expireTimeout: timeout
        })
        return nativeObject
    }

    function makeEntry(nativeObject, local, timeoutOverride) {
        return entryComponent.createObject(testCase, {
            owner: owner,
            nativeNotification: nativeObject,
            key: "test",
            kind: local ? "screenshot" : "standard",
            screenName: "HDMI-A-1",
            local: local,
            timeoutOverride: timeoutOverride === undefined ? -1 : timeoutOverride
        })
    }

    function init() {
        owner.closedEntry = null
        owner.closedReason = null
        owner.closedCount = 0
        owner.updateCount = 0
    }

    function test_lowTimeoutAndPause() {
        const nativeObject = makeNative(0, -1)
        const entry = makeEntry(nativeObject, false, -1)
        entry.start()
        compare(entry.resolvedTimeoutMs, 120)
        verify(entry.timerActive)
        wait(35)
        entry.pause("hover")
        verify(entry.paused)
        wait(130)
        compare(owner.closedCount, 0)
        entry.pause("reply")
        entry.resume("hover")
        verify(entry.paused)
        entry.resume("reply")
        verify(!entry.paused)
        verify(entry.timerActive)
        wait(130)
        compare(owner.closedCount, 1)
        compare(owner.closedReason, 1)
        entry.destroy()
        nativeObject.destroy()
    }

    function test_criticalNeverExpires() {
        const nativeObject = makeNative(2, 60)
        const entry = makeEntry(nativeObject, false, -1)
        entry.start()
        compare(entry.resolvedTimeoutMs, -1)
        verify(!entry.timerActive)
        wait(110)
        compare(owner.closedCount, 0)
        entry.destroy()
        nativeObject.destroy()
    }

    function test_applicationTimeoutOverride() {
        const nativeObject = makeNative(0, 70)
        const entry = makeEntry(nativeObject, false, -1)
        entry.start()
        compare(entry.resolvedTimeoutMs, 70)
        wait(110)
        compare(owner.closedCount, 1)
        entry.destroy()
        nativeObject.destroy()
    }

    function test_neverExpireTimeoutZero() {
        const nativeObject = makeNative(1, 0)
        const entry = makeEntry(nativeObject, false, -1)
        entry.start()
        compare(entry.resolvedTimeoutMs, -1)
        verify(!entry.timerActive)
        wait(80)
        compare(owner.closedCount, 0)
        entry.destroy()
        nativeObject.destroy()
    }

    function test_screenshotTimeoutAndClose() {
        const entry = makeEntry(null, true, 80)
        entry.start()
        compare(entry.resolvedTimeoutMs, 80)
        wait(120)
        compare(owner.closedCount, 1)
        compare(owner.closedReason, "expired")
        entry.destroy()
    }

    function test_nativeUpdateResetsTimeout() {
        const nativeObject = makeNative(1, 300)
        const entry = makeEntry(nativeObject, false, -1)
        entry.start()
        compare(entry.resolvedTimeoutMs, 300)
        const beforeRevision = entry.revision
        nativeObject.expireTimeout = 75
        nativeObject.summaryChanged()
        wait(25)
        compare(entry.revision, beforeRevision + 1)
        compare(entry.resolvedTimeoutMs, 75)
        compare(owner.updateCount, 1)
        wait(110)
        compare(owner.closedCount, 1)
        entry.destroy()
        nativeObject.destroy()
    }
}
