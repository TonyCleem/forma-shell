import QtQuick
import QtTest
import "../core/KeyboardBacklight.js" as KeyboardBacklight

TestCase {
    name: "KeyboardBacklight"

    function test_levelStates() {
        compare(KeyboardBacklight.stateFor(0, 2), "off")
        compare(KeyboardBacklight.stateFor(1, 2), "low")
        compare(KeyboardBacklight.stateFor(2, 2), "high")
        compare(KeyboardBacklight.labelFor("off"), "OFF")
        compare(KeyboardBacklight.labelFor("low"), "LOW")
        compare(KeyboardBacklight.labelFor("high"), "HIGH")
    }

    function test_twoAndManyHardwareLevels() {
        compare(KeyboardBacklight.stateFor(0, 1), "off")
        compare(KeyboardBacklight.stateFor(1, 1), "high")
        compare(KeyboardBacklight.stateFor(1, 3), "low")
        compare(KeyboardBacklight.stateFor(2, 3), "high")
        compare(KeyboardBacklight.stateFor(3, 3), "high")
    }
}
