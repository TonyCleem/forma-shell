.pragma library

// Pure layout math shared by the Ambient slot delegate and its nested window
// strip. The capsule expands to the natural width of the window row while it
// fits in maxWidth. Beyond that boundary the layout keeps the largest possible
// run of full icons and exposes half of the previous/next icon at the clipped
// edges (Content Peek). There is no fixed icon limit and no reserved overflow
// zone; a side without hidden windows gets only the standard inner padding.

function contentWidth(count, options) {
    if (count <= 0)
        return 0;

    return 2 * (options.padding + options.borderWidth)
           + count * options.cell
           + Math.max(0, count - 1) * options.gap;
}

function peekLayout(windowCount, activeIndex, maxWidth, options) {
    const outPadding = options.padding + options.borderWidth;
    const cell = options.cell;
    const gap = options.gap;
    const step = cell + gap;
    const half = cell / 2;
    const limit = Math.max(0, maxWidth);

    if (windowCount <= 0) {
        return {
            width: 0,
            contentWidth: 0,
            first: 0,
            last: -1,
            leftPeek: false,
            rightPeek: false,
            scrollOffset: 0,
            fullCount: 0,
            overflow: false
        };
    }

    const naturalWidth = contentWidth(windowCount, options);
    if (naturalWidth <= limit + 0.5) {
        return {
            width: naturalWidth,
            contentWidth: naturalWidth - 2 * outPadding,
            first: 0,
            last: windowCount - 1,
            leftPeek: false,
            rightPeek: false,
            scrollOffset: 0,
            fullCount: windowCount,
            overflow: false
        };
    }

    const anchor = activeIndex >= 0
                   ? Math.min(windowCount - 1, activeIndex) : 0;

    // Find the largest fully visible run around the focused window whose
    // content plus the necessary half-peeks fits within maxWidth.
    for (let count = windowCount - 1; count >= 1; count--) {
        const first = Math.max(0,
                               Math.min(windowCount - count,
                                        anchor - Math.floor((count - 1) / 2)));
        const last = first + count - 1;
        const leftPeek = first > 0;
        const rightPeek = last < windowCount - 1;
        const innerWidth = count * cell
                           + Math.max(0, count - 1) * gap
                           + (leftPeek ? gap + half : 0)
                           + (rightPeek ? gap + half : 0);
        const width = 2 * outPadding + innerWidth;

        if (width <= limit + 0.5) {
            return {
                width: width,
                contentWidth: innerWidth,
                first: first,
                last: last,
                leftPeek: leftPeek,
                rightPeek: rightPeek,
                scrollOffset: first * step
                              - (leftPeek ? gap + half : 0),
                fullCount: count,
                overflow: true
            };
        }
    }

    // Extremely narrow capsule: keep one icon anchored to the focused window
    // and let the rounded clip handle the remaining space.
    const first = Math.max(0, Math.min(windowCount - 1, anchor));
    const leftPeek = first > 0;
    const rightPeek = first < windowCount - 1;
    const innerWidth = cell
                       + (leftPeek ? gap + half : 0)
                       + (rightPeek ? gap + half : 0);
    const width = Math.min(2 * outPadding + innerWidth, limit);

    return {
        width: width,
        contentWidth: Math.max(0, width - 2 * outPadding),
        first: first,
        last: first,
        leftPeek: leftPeek,
        rightPeek: rightPeek,
        scrollOffset: first * step - (leftPeek ? gap + half : 0),
        fullCount: 1,
        overflow: true
    };
}
