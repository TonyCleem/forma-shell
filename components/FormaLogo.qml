import QtQuick
import QtQuick.Controls.impl
import "../themes"

Item {
    id: root

    property color color: Theme.colors.ink
    property real size: Theme.metrics.logoSize

    implicitWidth: size
    implicitHeight: size

    readonly property real pixelRatio: Screen.devicePixelRatio > 0 ? Screen.devicePixelRatio : 1
    readonly property int pixelSize: Math.max(2, Math.ceil(root.size * root.pixelRatio * 2))

    IconImage {
        anchors.fill: parent
        source: Qt.resolvedUrl("../assets/icons/forma-logo.svg")
        sourceSize: Qt.size(root.pixelSize, root.pixelSize)
        fillMode: Image.PreserveAspectFit
        smooth: true
        antialiasing: true
        cache: true
        asynchronous: false
        mipmap: false
        color: root.color
    }
}
