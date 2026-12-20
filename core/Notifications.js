.pragma library

// Small pure helpers shared by the notification service and UI components.

function resolveTimeoutMs(urgency, expireTimeoutMs, timeouts) {
    const settings = timeouts || {}
    // Freedesktop urgency: 0 low, 1 normal, 2 critical.
    // Critical notifications never expire automatically.
    if (Number(urgency) === 2) return -1

    const timeout = Number(expireTimeoutMs)
    if (Number.isFinite(timeout)) {
        // 0 means "never expire" in the notification specification.
        if (timeout === 0) return -1
        // A positive value is the application-provided lifetime in milliseconds.
        if (timeout > 0) return timeout
        // -1 (or another negative value) asks the server to choose a default.
    }

    const fallback = Number(urgency) === 0 ? Number(settings.low) : Number(settings.normal)
    return Number.isFinite(fallback) && fallback > 0 ? fallback : -1
}

function defaultAction(notification) {
    if (!notification) return null
    const actions = notification.actions || []
    for (let index = 0; index < actions.length; ++index) {
        const action = actions[index]
        if (action && action.identifier === "default") return action
    }
    return null
}

function buttonActions(notification) {
    if (!notification) return []
    const actions = notification.actions || []
    const result = []
    for (let index = 0; index < actions.length; ++index) {
        const action = actions[index]
        if (action && action.identifier !== "default") result.push(action)
    }
    return result
}

function actionLabel(action) {
    if (!action) return ""
    const identifier = String(action.identifier || "").toLowerCase()
    if (identifier === "mark-read" || identifier === "mark_read"
        || identifier === "mark-as-read" || identifier === "mark_as_read") {
        return "Прочитано"
    }
    const text = String(action.text || "").trim()
    if (/^(mark (as )?read)$/i.test(text)) return "Прочитано"
    return text.length > 0 ? text : String(action.identifier || "")
}

function formatTime(timestampMs) {
    const date = new Date(Number(timestampMs))
    if (!Number.isFinite(date.getTime())) return ""
    const hours = String(date.getHours()).padStart(2, "0")
    const minutes = String(date.getMinutes()).padStart(2, "0")
    return hours + ":" + minutes
}

function encodePath(path) {
    return String(path || "").split("/").map(encodeURIComponent).join("/")
}

function fileUrl(path) {
    const value = String(path || "")
    if (value.length === 0) return ""
    if (value.startsWith("file://")) return value
    if (value.startsWith("/")) return "file://" + encodePath(value)
    return value
}

function imageSource(value) {
    const source = String(value || "").trim()
    if (source.length === 0) return ""
    if (source.startsWith("file://") || source.startsWith("image://")) return source
    if (source.startsWith("/")) return fileUrl(source)
    if (/^[A-Za-z][A-Za-z0-9+.-]*:/.test(source)) return source
    return fileUrl(source)
}
