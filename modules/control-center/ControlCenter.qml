import QtQuick
import QtQuick.Layouts
import "../../themes"
import "../../components"

ColumnLayout {
    id: root

    required property var network
    required property var bluetooth
    required property var audio
    required property var brightness
    required property string screenName
    property bool active: false

    spacing: Theme.spacing.sm

    component SectionLabel: Text {
        Layout.fillWidth: true
        color: Theme.colors.inkFaint
        font.family: Theme.typography.sans
        font.pixelSize: Theme.typography.captionSize
        font.weight: Theme.typography.weightMedium
    }

    SectionLabel { text: "Сеть" }

    NetworkSection {
        Layout.fillWidth: true
        service: root.network
        active: root.active
        maxListHeight: 108
    }

    Divider { Layout.fillWidth: true }

    SectionLabel { text: "Bluetooth" }

    BluetoothSection {
        Layout.fillWidth: true
        service: root.bluetooth
        active: root.active
        maxListHeight: 118
    }

    Divider { Layout.fillWidth: true }

    SectionLabel { text: "Звук" }

    VolumeSection {
        Layout.fillWidth: true
        audio: root.audio
        screenName: root.screenName
    }

    Divider { Layout.fillWidth: true }

    SectionLabel { text: "Яркость" }

    BrightnessSection {
        Layout.fillWidth: true
        brightness: root.brightness
        screenName: root.screenName
    }
}
