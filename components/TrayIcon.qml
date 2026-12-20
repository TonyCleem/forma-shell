import QtQuick
import "../themes"

Item {
    id: root

    property var trayItem: null
    property real size: Theme.metrics.iconSize

    implicitWidth: size
    implicitHeight: size

    readonly property string source: trayItem && trayItem.icon ? String(trayItem.icon) : ""
    readonly property real pixelRatio: Screen.devicePixelRatio > 0 ? Screen.devicePixelRatio : 1
    readonly property int pixelSize: Math.max(1, Math.ceil(root.width * root.pixelRatio))

    Image {
        id: iconImage
        anchors.fill: parent
        source: root.source
        sourceSize.width: root.pixelSize
        sourceSize.height: root.pixelSize
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: true
        asynchronous: true
        visible: status === Image.Ready
    }

    Icon {
        anchors.centerIn: parent
        size: Math.min(parent.width, parent.height) * 0.88
        name: "app-window"
        color: Theme.colors.inkMuted
        visible: iconImage.status !== Image.Ready
    }
}
