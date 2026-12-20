pragma Singleton
import QtQuick

QtObject {
    id: root

    // Per-output compositor scales keyed by output name, synchronized from
    // Umbriel output events by the shell root. Scale must never depend on
    // pointer/output focus: each surface uses the scale of its own output.
    property var outputScales: ({})
    property real scale: 1

    readonly property real effectiveScale: root.scale > 0 ? root.scale : 1

    function scaleForScreen(screenName: string): real {
        if (screenName && root.outputScales) {
            const value = Number(root.outputScales[String(screenName)])
            if (Number.isFinite(value) && value > 0) return value
        }
        return root.effectiveScale
    }
}
