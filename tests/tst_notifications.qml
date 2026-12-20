import QtQuick
import QtTest
import "../themes/Tokens.js" as Tokens
import "../core/Notifications.js" as Notifications

TestCase {
    name: "Notifications"

    function test_tokens() {
        for (const mode of ["dark", "light"]) {
            const tokens = Tokens.resolve({ themes: {} }, "default", mode)
            const settings = tokens.notifications
            verify(settings !== undefined)
            compare(settings.width, 330)
            compare(settings.gap, 6)
            compare(settings.maxVisible, 4)
            compare(settings.padding, 12)
            compare(settings.borderWidth, 1)
            compare(settings.iconSize, 32)
            compare(settings.iconGap, 10)
            compare(settings.titleSize, 13)
            compare(settings.bodySize, 13)
            compare(settings.metadataSize, 11)
            compare(settings.criticalBarWidth, 2)
            verify(settings.actionHeight >= 26 && settings.actionHeight <= 28)
            compare(settings.timeouts.low, 3000)
            compare(settings.timeouts.normal, 5000)
            compare(settings.timeouts.critical, -1)
            compare(settings.timeouts.screenshot, 10000)
            compare(settings.screenshot.width, 220)
            compare(settings.screenshot.padding, 3)
            compare(settings.screenshot.gap, 3)
            compare(settings.screenshot.buttonHeight, 28)
            compare(settings.screenshot.buttonGap, 1)
            verify(settings.screenshot.iconSize >= 15 && settings.screenshot.iconSize <= 16)
            compare(settings.reply.sendSize, 30)
            compare(settings.reply.fieldHeight, 30)
            compare(settings.reply.gap, 1)
            verify(tokens.colors.notificationSurface.length > 0)
            verify(tokens.colors.notificationBorder.length > 0)
            verify(tokens.colors.notificationCritical.length > 0)
            verify(tokens.colors.notificationSend.length > 0)
            verify(tokens.colors.notificationButtonHover.length > 0)
        }
    }

    function test_timeoutResolution() {
        const timeouts = { low: 3000, normal: 5000, critical: -1, screenshot: 10000 }
        compare(Notifications.resolveTimeoutMs(0, -1, timeouts), 3000)
        compare(Notifications.resolveTimeoutMs(1, -1, timeouts), 5000)
        compare(Notifications.resolveTimeoutMs(2, -1, timeouts), -1)
        compare(Notifications.resolveTimeoutMs(2, 5000, timeouts), -1)
        compare(Notifications.resolveTimeoutMs(0, 0, timeouts), -1)
        compare(Notifications.resolveTimeoutMs(1, 0, timeouts), -1)
        compare(Notifications.resolveTimeoutMs(0, 1500, timeouts), 1500)
        compare(Notifications.resolveTimeoutMs(1, 25000, timeouts), 25000)
        compare(Notifications.resolveTimeoutMs(0, -1, { low: 111, normal: 222 }), 111)
        compare(Notifications.resolveTimeoutMs(1, -1, { low: 111, normal: 222 }), 222)
    }

    function test_actionHelpers() {
        const defaultAction = { identifier: "default", text: "Open" }
        const reply = { identifier: "mark-read", text: "Mark as read" }
        const emptyLabel = { identifier: "custom", text: "  " }
        const notification = { actions: [defaultAction, reply, emptyLabel] }
        compare(Notifications.defaultAction(notification), defaultAction)
        compare(Notifications.defaultAction({ actions: [reply] }), null)
        const buttons = Notifications.buttonActions(notification)
        compare(buttons.length, 2)
        compare(buttons[0], reply)
        compare(buttons[1], emptyLabel)
        compare(Notifications.actionLabel(reply), "Прочитано")
        compare(Notifications.actionLabel({ identifier: "mark-read", text: "Mark as read" }), "Прочитано")
        compare(Notifications.actionLabel({ identifier: "open", text: "Mark as read" }), "Прочитано")
        compare(Notifications.actionLabel(emptyLabel), "custom")
    }

    function test_formattingAndPaths() {
        compare(Notifications.formatTime(new Date(2026, 0, 1, 9, 5).getTime()), "09:05")
        compare(Notifications.formatTime(new Date(2026, 0, 1, 0, 0).getTime()), "00:00")
        compare(Notifications.fileUrl("/tmp/a b.png"), "file:///tmp/a%20b.png")
        compare(Notifications.fileUrl("file:///tmp/a.png"), "file:///tmp/a.png")
        compare(Notifications.imageSource("/tmp/avatar.png"), "file:///tmp/avatar.png")
        compare(Notifications.imageSource("image://qsimage/1"), "image://qsimage/1")
        compare(Notifications.imageSource("file:///tmp/avatar.png"), "file:///tmp/avatar.png")
        compare(Notifications.imageSource(""), "")
    }

    function test_themeOverridesApplyToNotifications() {
        const resolved = Tokens.resolve({ themes: {} }, "default", "dark")
        const overridden = Tokens.applyOverrides(resolved, {
            notifications: {
                timeouts: { low: 7000, screenshot: 12000 }
            }
        })
        compare(overridden.notifications.timeouts.low, 7000)
        compare(overridden.notifications.timeouts.normal, 5000)
        compare(overridden.notifications.timeouts.screenshot, 12000)
        compare(overridden.notifications.width, 330)
    }
}
