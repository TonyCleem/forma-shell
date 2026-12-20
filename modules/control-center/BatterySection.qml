pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import "../../themes"
import "../../components"

ColumnLayout {
    id: root

    required property var battery
    required property var powerProfiles
    required property var chargeLimit
    property string screenName: ""

    spacing: 0

    readonly property bool batteryAvailable: root.battery !== null && root.battery.available
    readonly property int levelPercent: root.batteryAvailable ? root.battery.percent : 0
    readonly property color levelColor: !root.batteryAvailable ? Theme.colors.inkFaint
        : root.levelPercent <= 10 ? Theme.colors.danger
        : root.levelPercent <= 20 ? Theme.colors.warning
        : Theme.colors.ink
    readonly property string profileStatusText: {
        if (!root.powerProfiles) return ""
        if (root.powerProfiles.profileError.length > 0) return root.powerProfiles.profileError
        if (!root.powerProfiles.available) return "Служба профилей питания недоступна"
        return root.powerProfiles.degradationText
    }
    readonly property var powerModeModel: {
        const serviceAvailable = root.powerProfiles !== null && root.powerProfiles.available
        const performanceAvailable = serviceAvailable
            && root.powerProfiles.hasPerformanceProfile
        return [
            {
                value: PowerProfile.Performance,
                label: "Мощность",
                icon: "zap",
                enabled: performanceAvailable,
                actionDescription: "Выбрать режим питания",
                disabledDescription: serviceAvailable
                    ? "Недоступно на этом устройстве"
                    : "Служба профилей питания недоступна"
            },
            {
                value: PowerProfile.Balanced,
                label: "Баланс",
                icon: "gauge",
                enabled: serviceAvailable,
                actionDescription: "Выбрать режим питания",
                disabledDescription: "Служба профилей питания недоступна"
            },
            {
                value: PowerProfile.PowerSaver,
                label: "Экономия",
                icon: "leaf",
                enabled: serviceAvailable,
                actionDescription: "Выбрать режим питания",
                disabledDescription: "Служба профилей питания недоступна"
            }
        ]
    }
    readonly property int activeModeIndex: {
        if (!root.powerProfiles) return -1
        if (root.powerProfiles.profile === PowerProfile.Performance) return 0
        if (root.powerProfiles.profile === PowerProfile.Balanced) return 1
        if (root.powerProfiles.profile === PowerProfile.PowerSaver) return 2
        return -1
    }

    // Battery state
    Item {
        Layout.fillWidth: true
        implicitHeight: infoColumn.implicitHeight + Theme.metrics.batteryPadding * 2

        ColumnLayout {
            id: infoColumn
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: Theme.metrics.batteryPadding
            anchors.leftMargin: Theme.metrics.batteryPadding
            anchors.rightMargin: Theme.metrics.batteryPadding
            spacing: Theme.spacing.sm

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                Text {
                    Layout.fillWidth: true
                    text: "Батарея"
                    color: Theme.colors.inkMuted
                    font.family: Theme.typography.sans
                    font.pixelSize: Theme.typography.labelSize
                    font.weight: Theme.typography.weightRegular
                    elide: Text.ElideRight
                }

                Text {
                    Layout.alignment: Qt.AlignVCenter
                    text: root.batteryAvailable ? root.battery.statusText : "Не найдена"
                    color: Theme.colors.inkMuted
                    font.family: Theme.typography.sans
                    font.pixelSize: Theme.typography.labelSize
                    font.weight: Theme.typography.weightRegular
                    elide: Text.ElideRight
                }
            }

            Item {
                id: percentBlock
                Layout.preferredWidth: implicitWidth
                Layout.preferredHeight: percentNumber.implicitHeight
                implicitWidth: percentNumber.implicitWidth + Theme.spacing.xxs
                    + percentUnit.implicitWidth
                implicitHeight: percentNumber.implicitHeight

                Text {
                    id: percentNumber
                    anchors.left: parent.left
                    text: root.batteryAvailable ? String(root.battery.percent) : "—"
                    color: root.levelColor
                    font.family: Theme.typography.mono
                    font.pixelSize: Theme.typography.batteryPercentSize
                    font.weight: Theme.typography.weightMedium
                }

                Text {
                    id: percentUnit
                    anchors.left: percentNumber.right
                    anchors.leftMargin: Theme.spacing.xxs
                    anchors.baseline: percentNumber.baseline
                    text: "%"
                    color: root.levelColor
                    font.family: Theme.typography.sans
                    font.pixelSize: Theme.typography.batteryPercentUnitSize
                    font.weight: Theme.typography.weightMedium
                }
            }

            SegmentedBar {
                Layout.fillWidth: true
                Layout.preferredHeight: implicitHeight
                visible: root.batteryAvailable
                from: 0
                to: 100
                value: root.batteryAvailable ? root.battery.level : 0
                segments: Theme.metrics.segmentedSegments
                screenName: root.screenName
                partialFill: true
                filledColor: root.levelColor
                emptyColor: Theme.colors.borderStrong
            }
        }
    }

    Divider { Layout.fillWidth: true }

    // Power profiles
    Item {
        Layout.fillWidth: true
        implicitHeight: powerColumn.implicitHeight + Theme.metrics.batteryPadding * 2

        ColumnLayout {
            id: powerColumn
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: Theme.metrics.batteryPadding
            anchors.leftMargin: Theme.metrics.batteryPadding
            anchors.rightMargin: Theme.metrics.batteryPadding
            spacing: Theme.spacing.md

            Text {
                Layout.fillWidth: true
                text: "Режим питания"
                color: Theme.colors.inkMuted
                font.family: Theme.typography.sans
                font.pixelSize: Theme.typography.labelSize
                font.weight: Theme.typography.weightRegular
            }

            UnderlineTabs {
                Layout.fillWidth: true
                Layout.preferredHeight: implicitHeight
                model: root.powerModeModel
                currentIndex: root.activeModeIndex
                interactive: root.powerProfiles !== null && root.powerProfiles.available
                busy: root.powerProfiles !== null && root.powerProfiles.profilePending
                iconSize: Theme.metrics.batteryModeIconSize
                iconTextGap: Theme.metrics.batteryModeGap
                indicatorGap: Theme.metrics.batteryModeGap
                indicatorThickness: Theme.metrics.tabIndicatorThickness
                activeColor: Theme.colors.ink
                inactiveColor: Theme.colors.inkMuted
                baseIndicatorColor: Theme.colors.borderStrong
                activeIndicatorColor: Theme.colors.ink
                previewIndicatorColor: Theme.colors.inkMuted
                onSelected: index => {
                    const mode = root.powerModeModel[index]
                    if (root.powerProfiles && mode)
                        root.powerProfiles.setProfile(mode.value)
                }
            }

            Text {
                Layout.fillWidth: true
                visible: text.length > 0
                text: root.profileStatusText
                color: root.powerProfiles && (root.powerProfiles.profileError.length > 0
                    || !root.powerProfiles.available) ? Theme.colors.danger : Theme.colors.inkMuted
                font.family: Theme.typography.sans
                font.pixelSize: Theme.typography.captionSize
                wrapMode: Text.WordWrap
            }
        }
    }

    Divider { Layout.fillWidth: true }

    // Charge limit
    Item {
        Layout.fillWidth: true
        implicitHeight: limitRow.implicitHeight + Theme.metrics.batteryPadding * 2

        RowLayout {
            id: limitRow
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: Theme.metrics.batteryPadding
            anchors.leftMargin: Theme.metrics.batteryPadding
            anchors.rightMargin: Theme.metrics.batteryPadding
            spacing: Theme.spacing.lg

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.xxs

                Text {
                    Layout.fillWidth: true
                    text: "Ограничение заряда"
                    color: Theme.colors.ink
                    font.family: Theme.typography.sans
                    font.pixelSize: Theme.typography.labelSize
                    font.weight: Theme.typography.weightMedium
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    text: root.chargeLimit ? root.chargeLimit.description : "Недоступно"
                    color: Theme.colors.inkMuted
                    font.family: Theme.typography.sans
                    font.pixelSize: Theme.typography.labelSize
                    font.weight: Theme.typography.weightRegular
                    wrapMode: Text.WordWrap
                }

                Text {
                    Layout.fillWidth: true
                    visible: root.chargeLimit !== null && root.chargeLimit.error.length > 0
                    text: root.chargeLimit ? root.chargeLimit.error : ""
                    color: Theme.colors.danger
                    font.family: Theme.typography.sans
                    font.pixelSize: Theme.typography.captionSize
                    wrapMode: Text.WordWrap
                }
            }

            ToggleSwitch {
                Layout.alignment: Qt.AlignVCenter
                trackWidth: Theme.metrics.batteryToggleWidth
                trackHeight: Theme.metrics.batteryToggleHeight
                trackRadius: Theme.radii.batteryToggleTrack
                knobSize: Theme.metrics.batteryToggleKnobSize
                knobRadius: Theme.radii.batteryToggleKnob
                knobInset: Theme.metrics.batteryToggleInset
                activeColor: Theme.colors.switchTrackOn
                inactiveColor: Theme.colors.switchTrackOff
                knobColor: Theme.colors.switchKnob
                checked: root.chargeLimit !== null && root.chargeLimit.enabled
                enabled: root.chargeLimit !== null && root.chargeLimit.available
                interactive: root.chargeLimit !== null && root.chargeLimit.toggleEnabled
                label: "Ограничение заряда"
                onToggled: value => {
                    if (root.chargeLimit) root.chargeLimit.setEnabled(value)
                }
            }
        }
    }
}
