pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../themes"
import "../../components"

ColumnLayout {
    id: root

    property int monthOffset: 0

    readonly property var dateLocale: Qt.locale("ru_RU")
    readonly property date today: clock.date
    readonly property date month: new Date(today.getFullYear(), today.getMonth() + monthOffset, 1)
    readonly property int firstDay: (month.getDay() + 6) % 7
    readonly property var monthNames: [
        "Январь", "Февраль", "Март", "Апрель", "Май", "Июнь",
        "Июль", "Август", "Сентябрь", "Октябрь", "Ноябрь", "Декабрь"
    ]
    readonly property string monthTitle: monthNames[month.getMonth()] + " " + month.getFullYear()

    spacing: Theme.spacing.md

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.xs

        IconButton {
            icon: "chevron-left"
            iconSize: 14
            label: "Предыдущий месяц"
            onClicked: root.monthOffset -= 1
        }

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: root.monthTitle
            color: Theme.colors.ink
            font.family: Theme.typography.sans
            font.pixelSize: Theme.typography.titleSize
            font.weight: Theme.typography.weightMedium
        }

        IconButton {
            icon: "chevron-right"
            iconSize: 14
            label: "Следующий месяц"
            onClicked: root.monthOffset += 1
        }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 7
        columnSpacing: Theme.spacing.xxs
        rowSpacing: Theme.spacing.xxs

        Repeater {
            model: ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"]

            Text {
                required property string modelData
                Layout.fillWidth: true
                Layout.preferredHeight: 22
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: modelData
                color: Theme.colors.inkFaint
                font.family: Theme.typography.sans
                font.pixelSize: Theme.typography.captionSize
                font.weight: Theme.typography.weightMedium
            }
        }

        Repeater {
            model: 42

            Rectangle {
                id: dayCell
                required property int index

                readonly property date cellDate: new Date(root.month.getFullYear(), root.month.getMonth(),
                    index - root.firstDay + 1)
                readonly property bool inMonth: cellDate.getMonth() === root.month.getMonth()
                readonly property bool isToday: cellDate.toDateString() === root.today.toDateString()
                readonly property bool isWeekend: cellDate.getDay() === 0 || cellDate.getDay() === 6

                Layout.fillWidth: true
                Layout.preferredHeight: 30
                radius: Theme.radii.control
                color: isToday ? Theme.colors.inverse : "transparent"

                Text {
                    anchors.fill: parent
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: dayCell.cellDate.getDate()
                    color: dayCell.isToday ? Theme.colors.inverseInk
                        : dayCell.inMonth ? (dayCell.isWeekend ? Theme.colors.inkMuted : Theme.colors.ink)
                        : Theme.colors.inkFaint
                    opacity: dayCell.inMonth || dayCell.isToday ? 1 : 0.5
                    font.family: Theme.typography.mono
                    font.pixelSize: Theme.typography.captionSize
                    font.weight: dayCell.isToday ? Theme.typography.weightSemiBold : Theme.typography.weightRegular
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm

        Text {
            Layout.fillWidth: true
            text: {
                const value = root.today.toLocaleDateString(root.dateLocale, "dddd, d MMMM yyyy")
                return value.length > 0 ? value.charAt(0).toUpperCase() + value.slice(1) : value
            }
            color: Theme.colors.inkMuted
            font.family: Theme.typography.sans
            font.pixelSize: Theme.typography.captionSize
            elide: Text.ElideRight
        }

        TextButton {
            compact: true
            visible: root.monthOffset !== 0
            text: "Сегодня"
            onClicked: root.monthOffset = 0
        }
    }
}
