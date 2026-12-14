pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Resolves desktop icon names to real installed icon files.
// The Qt icon provider on this system falls back to a generic blue executable
// texture for some hicolor/pixmaps icons, so we build a one-time index of the
// standard application icon directories and use the provider only as a final
// fallback. This is the only extra startup process; the dock uses the cache.
Singleton {
    id: root

    property bool ready: false
    property var iconPaths: ({})

    // A few installed bitmap icons include large transparent margins. Cropping
    // to their measured alpha bounds keeps the visible glyph optically equal to
    // icons that already fill their canvas. ChatGPT 1024x1024: content bbox
    // (84, 94, 856, 856).
    readonly property var contentRects: ({
        "chatgpt": { x: 84, y: 94, width: 856, height: 856 }
    })

    function contentRect(iconName) {
        const key = String(iconName || "").toLowerCase();
        const rect = contentRects[key];
        if (!rect)
            return Qt.rect(0, 0, 0, 0);
        return Qt.rect(rect.x, rect.y, rect.width, rect.height);
    }

    function source(iconName) {
        if (!iconName)
            return "";

        if (iconName.charAt(0) === "/")
            return "file://" + iconName;

        const key = iconName.toLowerCase();
        if (iconPaths[key])
            return "file://" + iconPaths[key];

        return Quickshell.iconPath(iconName, true);
    }

    Process {
        id: finder
        command: ["sh", "-c", "find /usr/share/icons/hicolor/256x256/apps /usr/share/icons/hicolor/128x128/apps /usr/share/icons/hicolor/scalable/apps /usr/share/pixmaps /usr/share/icons/Adwaita/256x256/apps /usr/share/icons/Adwaita/scalable/apps /usr/local/share/icons/hicolor/256x256/apps /usr/local/share/icons/hicolor/128x128/apps /usr/local/share/icons/hicolor/scalable/apps \"$HOME/.local/share/icons/hicolor/256x256/apps\" \"$HOME/.local/share/icons/hicolor/128x128/apps\" \"$HOME/.local/share/icons/hicolor/scalable/apps\" -maxdepth 1 -type f \\( -iname '*.png' -o -iname '*.svg' \\) 2>/dev/null"]
        running: true

        stdout: StdioCollector {
            id: output
            waitForEnd: true
        }

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                return;

            const map = ({});
            const lines = output.text.split("\n");
            for (let i = 0; i < lines.length; i++) {
                const path = lines[i].trim();
                if (!path)
                    continue;
                const base = path.slice(path.lastIndexOf("/") + 1);
                const dot = base.lastIndexOf(".");
                if (dot <= 0)
                    continue;
                const key = base.slice(0, dot).toLowerCase();
                if (!map[key])
                    map[key] = path;
            }
            root.iconPaths = map;
            root.ready = true;
        }
    }
}
