import QtQuick
import "../themes"

Rectangle {
    id: root

    property alias text: input.text
    property alias input: input
    property string placeholderText: ""
    property bool password: false
    property bool framed: true
    property int fontSize: Theme.typography.labelSize
    property real fieldHeight: 28
    property real horizontalPadding: Theme.spacing.md
    property real cornerRadius: Theme.radii.control
    property color fieldColor: Theme.colors.surfaceRaised
    property color borderColor: Theme.colors.border
    property color focusedBorderColor: Theme.colors.focus
    property color textColor: Theme.colors.ink
    property color placeholderColor: Theme.colors.inkFaint
    property color selectionColor: Theme.colors.borderStrong
    property color selectedTextColor: Theme.colors.ink

    signal accepted
    signal cancelled
    signal textEdited(string value)
    signal focused
    signal upPressed
    signal downPressed

    function forceInputFocus(): void {
        input.forceActiveFocus()
    }

    implicitHeight: fieldHeight
    radius: root.framed ? root.cornerRadius : 0
    color: root.framed ? root.fieldColor : "transparent"
    border.width: root.framed ? 1 : 0
    border.color: input.activeFocus ? root.focusedBorderColor : root.borderColor

    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: root.horizontalPadding
        anchors.rightMargin: root.horizontalPadding
        verticalAlignment: TextInput.AlignVCenter
        color: root.textColor
        selectionColor: root.selectionColor
        selectedTextColor: root.selectedTextColor
        font.family: Theme.typography.sans
        font.pixelSize: root.fontSize
        echoMode: root.password ? TextInput.Password : TextInput.Normal
        passwordCharacter: "•"
        clip: true
        activeFocusOnTab: true
        onActiveFocusChanged: {
            if (activeFocus) root.focused()
        }
        onAccepted: root.accepted()
        onTextEdited: root.textEdited(text)
        Keys.onEscapePressed: event => {
            root.cancelled()
            event.accepted = true
        }
        Keys.onUpPressed: event => {
            root.upPressed()
            event.accepted = true
        }
        Keys.onDownPressed: event => {
            root.downPressed()
            event.accepted = true
        }
    }

    Text {
        anchors.left: parent.left
        anchors.leftMargin: root.horizontalPadding
        anchors.right: parent.right
        anchors.rightMargin: root.horizontalPadding
        anchors.verticalCenter: parent.verticalCenter
        visible: input.text.length === 0
        text: root.placeholderText
        color: root.placeholderColor
        font.family: Theme.typography.sans
        font.pixelSize: root.fontSize
        elide: Text.ElideRight
    }
}
