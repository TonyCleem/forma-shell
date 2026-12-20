#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
runner=$(command -v qmltestrunner || true)
if [[ -z "$runner" && -x /usr/lib/qt6/bin/qmltestrunner ]]; then
    runner=/usr/lib/qt6/bin/qmltestrunner
fi
if [[ -z "$runner" ]]; then
    printf 'qmltestrunner не найден.\n' >&2
    exit 1
fi

work=$(mktemp -d "${TMPDIR:-/tmp}/forma-scroll-tests.XXXXXX")
trap 'rm -rf -- "$work"' EXIT

mkdir -p "$work/modules/bar" "$work/themes" "$work/components" "$work/core"
cp "$root/modules/bar/RunningApps.qml" "$work/modules/bar/RunningApps.qml"
cp "$root/core/WheelScroll.js" "$work/core/WheelScroll.js"
cp "$root/core/Notifications.js" "$work/core/Notifications.js"
cp "$root/core/NotificationEntry.qml" "$work/core/NotificationEntry.qml"
cp "$root/tests/tst_runningapps.qml" "$work/tst_runningapps.qml"
cp "$root/tests/tst_notificationentry.qml" "$work/tst_notificationentry.qml"

cat > "$work/themes/Theme.qml" <<'QML'
pragma Singleton
import QtQuick

QtObject {
    property var colors: ({
        ink: "#eeeeee", inkMuted: "#aaaaaa", selected: "#242424",
        hover: "#1f1f1f", borderStrong: "#3e3e3e", focus: "#eeeeee"
    })
    property var typography: ({
        mono: "monospace", sans: "sans-serif", captionSize: 11,
        weightMedium: 500, weightSemiBold: 600
    })
    property var metrics: ({
        barItemHeight: 34, windowMaxWidth: 360, appCellWidth: 28,
        appCellGap: 2, iconSize: 18
    })
    property var radii: ({ barItem: 0 })
    property var opacity: ({ barItemHover: 1 })
    property var notifications: ({
        timeouts: { low: 120, normal: 160, critical: -1, screenshot: 200 }
    })
}
QML
printf 'singleton Theme 1.0 Theme.qml\n' > "$work/themes/qmldir"
printf 'AppIcon 1.0 AppIcon.qml\n' > "$work/components/qmldir"
cat > "$work/components/AppIcon.qml" <<'QML'
import QtQuick

Item {
    property string appId: ""
    property real size: 18
    implicitWidth: size
    implicitHeight: size
    Rectangle { anchors.fill: parent; color: "#333333" }
}
QML

QT_QPA_PLATFORM=offscreen "$runner" -input "$work/tst_runningapps.qml"
QT_QPA_PLATFORM=offscreen "$runner" -input "$work/tst_notificationentry.qml"
QT_QPA_PLATFORM=offscreen "$runner" -input "$root/tests/tst_notifications.qml"
QT_QPA_PLATFORM=offscreen "$runner" -input "$root/tests/tst_wheelscroll.qml"
QT_QPA_PLATFORM=offscreen "$runner" -input "$root/tests/tst_keyboardbacklight.qml"
QT_QPA_PLATFORM=offscreen "$runner" -input "$root/tests/tst_osdmetrics.qml"
