import QtQuick
import QtTest
import "modules/bar"

TestCase {
    id: testCase
    name: "RunningAppsScroll"
    visible: true
    width: 500
    height: 120
    when: windowShown

    property var selectedIds: []

    RunningApps {
        id: apps
        x: 0
        y: 0
        width: implicitWidth
        maxWidth: 200
        focusedWindowId: "w1"
        windows: [
            { id: "w1", app_id: "a", title: "1" },
            { id: "w2", app_id: "a", title: "2" },
            { id: "w3", app_id: "a", title: "3" },
            { id: "w4", app_id: "a", title: "4" },
            { id: "w5", app_id: "a", title: "5" },
            { id: "w6", app_id: "a", title: "6" },
            { id: "w7", app_id: "a", title: "7" },
            { id: "w8", app_id: "a", title: "8" },
            { id: "w9", app_id: "a", title: "9" },
            { id: "w10", app_id: "a", title: "10" },
            { id: "w11", app_id: "a", title: "11" },
            { id: "w12", app_id: "a", title: "12" },
            { id: "w13", app_id: "a", title: "13" },
            { id: "w14", app_id: "a", title: "14" },
            { id: "w15", app_id: "a", title: "15" }
        ]
        onWindowSelected: window => testCase.selectedIds.push(String(window.id))
    }

    RunningApps {
        id: singleApp
        x: 0
        y: 40
        width: implicitWidth
        maxWidth: 200
        focusedWindowId: "only"
        windows: [
            { id: "only", app_id: "a", title: "Only" }
        ]
        onWindowSelected: window => testCase.selectedIds.push(String(window.id))
    }

    function wheel(px, py, ax, ay) {
        return {
            pixelDelta: { x: px, y: py },
            angleDelta: { x: ax, y: ay },
            accepted: false
        }
    }

    function init() {
        testCase.selectedIds = []
        apps.pendingWindowId = ""
        apps.focusedWindowId = "w1"
        singleApp.pendingWindowId = ""
        singleApp.focusedWindowId = "only"
    }

    function test_mouseWheelOverIconCyclesWindows() {
        wait(50)
        mouseWheel(apps, 14, 17, 0, -120)
        compare(testCase.selectedIds, ["w2"])
        mouseWheel(apps, 14, 17, 0, 120)
        compare(testCase.selectedIds, ["w2", "w1"])
    }

    function test_mouseWheelOverGapCyclesWindows() {
        wait(50)
        mouseWheel(apps, 29, 17, 0, -120)
        compare(testCase.selectedIds, ["w2"])
    }

    function test_touchpadPixelDeltaCyclesWindows() {
        wait(50)
        const down = wheel(0, -4, 0, 0)
        apps.handleWheel(down)
        verify(down.accepted)
        compare(testCase.selectedIds, ["w2"])
        const up = wheel(0, 4, 0, 0)
        apps.handleWheel(up)
        compare(testCase.selectedIds, ["w2", "w1"])
    }

    function test_rapidScrollAdvancesWhileFocusEventLags() {
        wait(50)
        apps.handleWheel(wheel(0, -4, 0, 0))
        apps.handleWheel(wheel(0, -4, 0, 0))
        apps.handleWheel(wheel(0, -4, 0, 0))
        compare(testCase.selectedIds, ["w2", "w3", "w4"])
        compare(apps.activeWindowId, "w4")
        apps.focusedWindowId = "w4"
        compare(apps.pendingWindowId, "")
    }

    function test_wrapAroundAndSingleWindow() {
        wait(50)
        apps.focusedWindowId = "w15"
        mouseWheel(apps, 14, 17, 0, -120)
        compare(testCase.selectedIds, ["w1"])
        testCase.selectedIds = []
        mouseWheel(singleApp, 14, 57, 0, -120)
        compare(testCase.selectedIds, [])
    }
}
