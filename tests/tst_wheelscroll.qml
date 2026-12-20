import QtQuick
import QtTest
import "../core/WheelScroll.js" as WheelScroll

TestCase {
    name: "WheelScroll"

    function wheel(px, py, ax, ay) {
        return {
            pixelDelta: { x: px, y: py },
            angleDelta: { x: ax, y: ay },
            accepted: false
        }
    }

    function test_verticalMouseWheel() {
        const event = wheel(0, 0, 0, 120)
        compare(WheelScroll.verticalPixels(event, 40), 40)
        const state = WheelScroll.createState()
        compare(WheelScroll.consumeStep(event, state, 40, 0), 1)
        compare(WheelScroll.consumeStep(wheel(0, 0, 0, -120), state, 40, 0), -1)
    }

    function test_touchpadPixelAccumulation() {
        const state = WheelScroll.createState()
        compare(WheelScroll.consumeStep(wheel(0, 14, 0, 0), state, 40, 0), 0)
        compare(WheelScroll.consumeStep(wheel(0, 14, 0, 0), state, 40, 0), 0)
        compare(WheelScroll.consumeStep(wheel(0, 14, 0, 0), state, 40, 0), 1)
        verify(state.accumulator > 0)
        compare(WheelScroll.consumeStep(wheel(0, -40, 0, 0), state, 40, 0), -1)
    }

    function test_smoothDeltaPrefersPixelAndDominantAxis() {
        compare(WheelScroll.smoothDelta(wheel(8, 3, 0, 0), 60), 8)
        compare(WheelScroll.smoothDelta(wheel(2, -9, 0, 0), 60), -9)
        compare(WheelScroll.smoothDelta(wheel(0, 0, 0, 120), 60), 60)
        compare(WheelScroll.smoothDelta(wheel(0, 0, -120, 0), 60), -60)
    }

    function test_anyAxisForWorkspaces() {
        const state = WheelScroll.createState()
        compare(WheelScroll.consumeStep(wheel(40, 0, 0, 0), state, 40, 0, true), 1)
    }

    function test_workspaceSensitivityWithoutGestureDelay() {
        const state = WheelScroll.createState()
        compare(WheelScroll.WORKSPACE_STEP_PIXELS, 4)
        compare(WheelScroll.consumeStep(wheel(0, 2, 0, 0), state,
            WheelScroll.WORKSPACE_STEP_PIXELS, 0, true), 0)
        compare(WheelScroll.consumeStep(wheel(0, 2, 0, 0), state,
            WheelScroll.WORKSPACE_STEP_PIXELS, 0, true), 1)
        compare(WheelScroll.consumeStep(wheel(0, 0, 0, 120), state,
            WheelScroll.WORKSPACE_STEP_PIXELS, 0, true), 1)
        compare(WheelScroll.consumeStep(wheel(0, 0, 0, -120), state,
            WheelScroll.WORKSPACE_STEP_PIXELS, 0, true), -1)
    }

    function test_touchpadGestureLock() {
        const state = WheelScroll.createState()
        compare(WheelScroll.consumeStep(wheel(0, 50, 0, 0), state, 40, 140, true), 1)
        verify(state.locked)
        compare(WheelScroll.consumeStep(wheel(0, 50, 0, 0), state, 40, 140, true), 0)
        state.lastEventAt = Date.now() - 200
        compare(WheelScroll.consumeStep(wheel(0, 50, 0, 0), state, 40, 140, true), 1)
    }
}
