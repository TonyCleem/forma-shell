import QtQuick
import Quickshell
import "../themes"

Item {
    id: root

    property string appId: ""
    property string themeIcon: ""
    property string fallbackIcon: "app-window"
    property real size: Theme.metrics.iconSize

    implicitWidth: size
    implicitHeight: size

    readonly property string iconName: {
        if (themeIcon.length > 0) return themeIcon
        const entry = appId.length > 0 ? DesktopEntries.heuristicLookup(appId) : null
        return entry?.icon || appId || ""
    }

    readonly property url resolvedSource: {
        if (iconName.length === 0) return ""
        if (iconName.startsWith("/")) return "file://" + iconName
        return Quickshell.iconPath(iconName, true) || ""
    }

    readonly property real pixelRatio: Screen.devicePixelRatio > 0 ? Screen.devicePixelRatio : 1
    readonly property int pixelSize: Math.max(1, Math.ceil(root.width * root.pixelRatio))

    Image {
        id: iconImage
        anchors.fill: parent
        source: root.resolvedSource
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
        size: Math.min(parent.width, parent.height) * 0.86
        name: root.fallbackIcon
        color: Theme.colors.inkMuted
        visible: iconImage.status !== Image.Ready
    }
}
