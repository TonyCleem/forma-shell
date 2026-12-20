import QtQuick
import "../themes"

Rectangle {
    id: root

    property bool vertical: false

    implicitWidth: vertical ? Theme.metrics.dividerThickness : 0
    implicitHeight: vertical ? Theme.metrics.dividerLength : Theme.metrics.dividerThickness
    color: Theme.colors.border
    opacity: Theme.opacity.divider
}
