.pragma library

const NOTCH = 120
const STEP_PIXELS = 40
const WORKSPACE_STEP_PIXELS = 4
const WINDOW_STEP_PIXELS = 4

function isPixelWheel(wheel) {
    if (!wheel || !wheel.pixelDelta) return false
    return wheel.pixelDelta.x !== 0 || wheel.pixelDelta.y !== 0
}

function verticalPixels(wheel, pagePixels) {
    if (!wheel) return 0
    const pixelDelta = wheel.pixelDelta
    if (pixelDelta && pixelDelta.y !== 0) return Number(pixelDelta.y) || 0
    const angleDelta = wheel.angleDelta
    if (angleDelta && angleDelta.y !== 0) {
        const page = pagePixels > 0 ? pagePixels : STEP_PIXELS
        return (Number(angleDelta.y) || 0) / NOTCH * page
    }
    return 0
}

function smoothDelta(wheel, pagePixels) {
    if (!wheel) return 0
    const pixelDelta = wheel.pixelDelta
    if (pixelDelta && (pixelDelta.x !== 0 || pixelDelta.y !== 0)) {
        return Math.abs(pixelDelta.x) > Math.abs(pixelDelta.y)
            ? Number(pixelDelta.x) || 0
            : Number(pixelDelta.y) || 0
    }
    const angleDelta = wheel.angleDelta
    const page = pagePixels > 0 ? pagePixels : STEP_PIXELS
    if (angleDelta && angleDelta.x !== 0
        && Math.abs(angleDelta.x) >= Math.abs(angleDelta.y)) {
        return (Number(angleDelta.x) || 0) / NOTCH * page
    }
    if (angleDelta && angleDelta.y !== 0)
        return (Number(angleDelta.y) || 0) / NOTCH * page
    return 0
}

function createState() {
    return {
        accumulator: 0,
        sign: 0,
        locked: false,
        lastEventAt: 0
    }
}

// Converts continuous touchpad and discrete mouse-wheel deltas into value steps.
// An optional cooldown locks a gesture until there is a pause longer than cooldownMs.
// When anyAxis is true, dominant horizontal deltas are accepted as well.
function consumeStep(wheel, state, pagePixels, cooldownMs, anyAxis) {
    if (!state) return 0
    const delta = anyAxis ? smoothDelta(wheel, pagePixels) : verticalPixels(wheel, pagePixels)
    if (delta === 0) return 0
    const now = Date.now()
    const cooldown = cooldownMs > 0 ? cooldownMs : 0
    if (cooldown > 0) {
        if (state.locked) {
            if (now - state.lastEventAt < cooldown) {
                state.lastEventAt = now
                state.accumulator = 0
                return 0
            }
            state.locked = false
            state.lastEventAt = 0
        }
    }
    const sign = delta > 0 ? 1 : -1
    if (state.sign !== sign) {
        state.accumulator = 0
        state.sign = sign
    }
    const threshold = pagePixels > 0 ? pagePixels : STEP_PIXELS
    state.accumulator += delta
    let steps = 0
    while (Math.abs(state.accumulator) >= threshold) {
        const direction = state.accumulator > 0 ? 1 : -1
        steps += direction
        state.accumulator -= direction * threshold
    }
    if (steps !== 0 && cooldown > 0) {
        state.locked = true
        state.lastEventAt = now
        state.accumulator = 0
    }
    return steps
}
