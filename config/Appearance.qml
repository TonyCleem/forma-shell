pragma Singleton

import QtQuick
import Quickshell

// User-facing appearance configuration.
// A future theme engine may write `mode` and replace palette values without
// touching widgets: widgets only consume semantic tokens from Theme.qml.
Singleton {
    id: root

    // "dark" | "light" | "auto" (auto follows the compositor portal in the future)
    property string mode: "dark"

    // Motion can be reduced for accessibility. Components read Motion tokens
    // through Theme rather than checking this flag themselves.
    property bool reduceMotion: false
}
