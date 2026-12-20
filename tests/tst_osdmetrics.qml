import QtQuick
import QtTest
import "../themes/Tokens.js" as Tokens

TestCase {
    name: "OsdMetrics"

    function test_noctaliaMatchedGeometry() {
        for (const mode of ["dark", "light"]) {
            const tokens = Tokens.resolve({ themes: {} }, "default", mode)
            compare(tokens.osd.height, 44)
            compare(tokens.osd.volumeWidth, 250)
            compare(tokens.osd.brightnessWidth, 250)
            compare(tokens.osd.keyboardBacklightWidth, 250)
            compare(tokens.osd.keyboardLayoutWidth, 250)
            compare(tokens.osd.paddingX, 12)
            compare(tokens.metrics.segmentedVolumeSegments, 30)
            compare(tokens.metrics.segmentedBrightnessSegments, 30)
        }
    }
}
