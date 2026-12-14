import QtQuick
import qs.theme

// Small square icon button used for running applications in the dock.
// Real application icons come from IconResolver; the line icon is only a
// last-resort fallback if no icon file or themed icon is available.
Item {
    id: root

    property string icon: ""
    property string iconSource: ""
    property rect sourceRect: Qt.rect(0, 0, 0, 0)
    property color iconColor: enabled ? Theme.iconDefault : Theme.iconMuted
    property bool active: false
    property real iconSize: Metrics.iconSize
    property real backgroundRadius: Metrics.iconButtonRadius
    property alias hovered: mouse.containsMouse

    property bool _imageFailed: false
    readonly property bool _hasImage: iconSource.length > 0 && !_imageFailed
    readonly property real _dpr: root.window && root.window.screen
                                  ? root.window.screen.devicePixelRatio : 1
    readonly property int _sourcePixels: Math.max(2,
                                                  Math.ceil(root.iconSize * _dpr * 2))

    signal clicked()

    implicitWidth: Metrics.iconButtonSize
    implicitHeight: Metrics.iconButtonSize

    onIconSourceChanged: _imageFailed = false

    Rectangle {
        anchors.fill: parent
        radius: root.backgroundRadius
        color: mouse.pressed
               ? Theme.surfacePressed
               : (mouse.containsMouse ? Theme.surfaceHover
                                      : (root.active ? Theme.surfaceHover : "transparent"))
        border.width: root.active ? Metrics.borderWidth : 0
        border.color: Theme.outline
        antialiasing: true

        Behavior on color {
            ColorAnimation { duration: Theme.reduceMotion ? 0 : Motion.fast; easing.type: Motion.easeOut }
        }
    }

    Icon {
        anchors.centerIn: parent
        visible: !root._hasImage
        name: root.icon
        color: root.iconColor
        size: root.iconSize
    }

    Image {
        anchors.centerIn: parent
        visible: root._hasImage
        width: root.iconSize
        height: root.iconSize
        source: root.iconSource
        sourceClipRect: root.sourceRect
        // Load at twice the physical target size. Qt performs the final
        // device-pixel-ratio scaling; the source size is not multiplied again
        // by layout code.
        sourceSize.width: root._sourcePixels
        sourceSize.height: root._sourcePixels
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        cache: true
        mipmap: false
        smooth: true

        onStatusChanged: {
            if (status === Image.Error)
                root._imageFailed = true;
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        enabled: root.enabled
        onClicked: root.clicked()
    }
}
