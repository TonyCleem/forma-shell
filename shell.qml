import QtQuick
import Quickshell
import qs.modules.bar

// Forma Shell entry point: composition only.
// Every screen gets its own panel; all system state lives in services.
ShellRoot {
    Variants {
        model: Quickshell.screens

        delegate: Component {
            Bar {
            }
        }
    }
}
