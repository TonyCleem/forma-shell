import QtQuick
import QtQuick.Layouts
import "../../themes"
import "../../components"

BarButton {
    id: root

    required property var umbriel

    readonly property var names: umbriel ? umbriel.keyboardLayoutNames : []
    readonly property int currentIndex: umbriel ? umbriel.keyboardLayoutIndex : -1
    readonly property string currentName: currentIndex >= 0 && currentIndex < names.length
        ? String(names[currentIndex]) : ""
    readonly property string code: formatCode(currentName)

    minimumWidth: Theme.metrics.controlSize
    accessibleName: "Раскладка клавиатуры: " + (currentName || "недоступна")
    accessibleDescription: "Выбрать раскладку"

    function formatCode(name: string): string {
        const value = String(name || "").toLowerCase()
        const languages = {
            english: "EN", russian: "RU", ukrainian: "UK", belarusian: "BE",
            german: "DE", french: "FR", spanish: "ES", italian: "IT",
            portuguese: "PT", polish: "PL", czech: "CS", slovak: "SK",
            turkish: "TR", arabic: "AR", hebrew: "HE", japanese: "JA",
            chinese: "ZH", korean: "KO"
        }
        for (const language of Object.keys(languages)) {
            if (value.startsWith(language)) return languages[language]
        }
        const letters = String(name || "").replace(/[^A-Za-zА-Яа-я]/g, "")
        return (letters.slice(0, 2) || "—").toUpperCase()
    }

    Text {
        Layout.alignment: Qt.AlignVCenter
        text: root.code
        color: Theme.colors.ink
        font.family: Theme.typography.mono
        font.pixelSize: Theme.typography.labelSize
        font.weight: Theme.typography.weightMedium
    }
}
