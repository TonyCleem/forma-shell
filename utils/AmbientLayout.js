.pragma library

// Pure layout math shared by the Ambient slot delegate and its nested window
// strip. Keeping it here guarantees that the slot width, the visible window
// count and the overflow navigation are always derived from the same formula.

function reservedEdgeWidth(options) {
    return 2 * options.edgeZone;
}

function contentWidth(count, options, controls) {
    if (count <= 0)
        return 0;

    let width = 2 * (options.padding + options.borderWidth)
                + count * options.cell
                + Math.max(0, count - 1) * options.gap;

    if (controls)
        width += reservedEdgeWidth(options);

    return width;
}

function capacity(maxWidth, options, controls) {
    if (maxWidth <= 0)
        return 0;

    const available = maxWidth
                      - 2 * (options.padding + options.borderWidth)
                      - (controls ? reservedEdgeWidth(options) : 0);

    return Math.max(0,
                    Math.floor((available + options.gap)
                               / (options.cell + options.gap)));
}

// Returns the number of windows that fit, whether the overflow chevrons are
// needed, and the exact content width for that state. When controls are
// enabled, both side zones are reserved for the overlay chevrons; the zones
// exist independently of hover, so the capsule never changes width when the
// chevrons fade in or out.
function layout(windowCount, maxWidth, options) {
    if (windowCount <= 0) {
        return {
            count: 0,
            overflow: false,
            controls: false,
            width: 0
        };
    }

    const plainCapacity = capacity(maxWidth, options, false);
    if (windowCount <= plainCapacity) {
        return {
            count: windowCount,
            overflow: false,
            controls: false,
            width: contentWidth(windowCount, options, false)
        };
    }

    const controlsCapacity = capacity(maxWidth, options, true);
    if (controlsCapacity >= 1) {
        const count = Math.min(windowCount, controlsCapacity);
        return {
            count: count,
            overflow: windowCount > count,
            controls: true,
            width: contentWidth(count, options, true)
        };
    }

    const count = Math.min(windowCount, Math.max(1, plainCapacity));
    return {
        count: count,
        overflow: windowCount > count,
        controls: false,
        width: contentWidth(count, options, false)
    };
}
