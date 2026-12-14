import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.theme

// Floating tooltip rendered as a layer surface rather than an xdg popup.
// xdg popups take a pointer grab on Wayland, which makes the hovered widget
// lose hover and flicker; a non-focusable overlay surface does not.
PanelWindow {
    id: root

    property Item anchorItem: null
    property var parentWindow: null
    property string text: ""
    property bool shown: false

    readonly property int contentPadding: Metrics.tooltipPadding
    readonly property real contentWidth: Math.min(320, Math.ceil(metrics.advanceWidth) + contentPadding * 2 + 4)
    property real anchorCenterX: 0

    visible: shown && text.length > 0 && anchorItem !== null && parentWindow !== null
    screen: parentWindow ? parentWindow.screen : null
    color: "transparent"
    implicitWidth: contentWidth
    implicitHeight: Metrics.tooltipHeight
    exclusiveZone: 0

    anchors {
        top: true
        left: true
    }

    margins {
        top: 0
        left: Math.max(Metrics.screenMargin,
                       Math.min((parentWindow ? parentWindow.screen.width : 0) - implicitWidth - Metrics.screenMargin,
                                anchorCenterX - implicitWidth / 2))
    }

    WlrLayershell.namespace: "forma-tooltip"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    function updateAnchor() {
        if (!anchorItem || !parentWindow)
            return;
        const point = anchorItem.mapToItem(parentWindow.contentItem,
                                           anchorItem.width / 2, 0);
        anchorCenterX = Metrics.screenMargin + point.x;
    }

    onShownChanged: {
        if (shown)
            Qt.callLater(updateAnchor);
    }

    onWidthChanged: {
        if (shown)
            updateAnchor();
    }

    TextMetrics {
        id: metrics
        font.family: Typography.family
        font.pixelSize: Typography.bodySize
        font.weight: Typography.medium
        text: root.text
    }

    Rectangle {
        anchors.fill: parent
        radius: Metrics.tooltipRadius
        color: Theme.surface
        border.width: Metrics.borderWidth
        border.color: Theme.outline
        antialiasing: true

        Text {
            anchors.fill: parent
            anchors.leftMargin: root.contentPadding
            anchors.rightMargin: root.contentPadding
            text: root.text
            color: Theme.foreground
            font.family: Typography.family
            font.pixelSize: Typography.bodySize
            font.weight: Typography.medium
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            textFormat: Text.PlainText
        }
    }
}
