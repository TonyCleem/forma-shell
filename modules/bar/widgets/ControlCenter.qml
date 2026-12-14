import QtQuick
import qs.theme
import qs.components

// Standalone control-centre button. The panel itself is a separate module;
// the bar only owns the compact launcher surface.
CircleButton {
    id: root

    property var barWindow: null

    Icon {
        name: "sliders"
        size: 15
        color: Theme.foreground
    }

    Tooltip {
        parentWindow: root.barWindow
        anchorItem: root
        shown: root.hovered
        text: "Control center"
    }
}
