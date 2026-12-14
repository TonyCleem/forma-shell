import QtQuick
import qs.theme
import qs.services
import qs.components

// Search button; the actual launcher is a service concern.
CircleButton {
    id: root

    property var barWindow: null

    onClicked: AppService.launchSearch()

    Icon {
        name: "search"
        size: 15
        color: Theme.foreground
    }

    Tooltip {
        parentWindow: root.barWindow
        anchorItem: root
        shown: root.hovered
        text: "Search"
    }
}
