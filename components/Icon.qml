import QtQuick
import "../themes"
import "../assets/icons/TablerIconMap.js" as TablerIconMap

Item {
    id: root

    property string name: ""
    property color color: Theme.colors.ink
    property real size: Theme.metrics.iconSize

    readonly property var glyphInfo: TablerIconMap.iconFor(root.name)
    readonly property string glyph: root.glyphInfo.glyph

    implicitWidth: size
    implicitHeight: size

    Text {
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: root.glyphInfo.x * root.size
        anchors.verticalCenterOffset: root.glyphInfo.y * root.size
        visible: root.glyph.length > 0
        text: root.glyph
        color: root.color
        font.family: Theme.typography.icons
        font.pixelSize: root.size
        font.weight: Font.Normal
        font.hintingPreference: Font.PreferNoHinting
        textFormat: Text.PlainText
        renderType: Text.NativeRendering
    }
}
