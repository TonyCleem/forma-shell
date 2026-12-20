.pragma library

function stateFor(value, maximum) {
    const level = Number(value) || 0
    const maxLevel = Number(maximum) || 0
    if (level <= 0) return "off"
    if (maxLevel <= 1) return "high"
    if (level * 2 <= maxLevel) return "low"
    return "high"
}

function labelFor(state) {
    if (state === "low") return "LOW"
    if (state === "high") return "HIGH"
    return "OFF"
}
