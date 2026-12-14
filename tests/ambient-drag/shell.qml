import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.theme
import qs.modules.bar.components

// Offscreen geometry and reorder-state check for the Ambient window strip.
// It never moves compositor windows; it drives the component properties that
// the interactive drag handlers set and verifies the resulting geometry.
ShellRoot {
    id: root

    property int failures: 0
    property int passes: 0
    property var widthStrips: []
    property var fakeWindows: [
        { address: "w1", appId: "one", title: "One", iconSource: "", iconRect: Qt.rect(0, 0, 0, 0) },
        { address: "w2", appId: "two", title: "Two", iconSource: "", iconRect: Qt.rect(0, 0, 0, 0) },
        { address: "w3", appId: "three", title: "Three", iconSource: "", iconRect: Qt.rect(0, 0, 0, 0) },
        { address: "w4", appId: "four", title: "Four", iconSource: "", iconRect: Qt.rect(0, 0, 0, 0) },
        { address: "w5", appId: "five", title: "Five", iconSource: "", iconRect: Qt.rect(0, 0, 0, 0) }
    ]

    function subset(count) {
        return fakeWindows.slice(0, count);
    }

    function check(name, actual, expected) {
        if (Math.abs(actual - expected) < 0.01) {
            root.passes++;
            console.log("PASS", name, actual);
        } else {
            root.failures++;
            console.log("FAIL", name, "actual", actual, "expected", expected);
        }
    }

    function verifyStrip(name, strip, expectedWidth) {
        check(name + ".width", strip.width, expectedWidth);
        check(name + ".tileCount", strip.tileCount, strip.windows.length);
        const step = Metrics.ambientWindowCell + Metrics.ambientWindowGap;
        for (let i = 0; i < strip.tileCount; i++) {
            const tile = strip.tileAt(i);
            check(name + ".tile" + i + ".x", tile.x,
                  tile.visualIndex * step);
        }
        // No two visible tiles may occupy the same cell.
        const seen = {};
        for (let i = 0; i < strip.tileCount; i++) {
            const tile = strip.tileAt(i);
            if (tile.dragSource)
                continue;
            const key = String(tile.visualIndex);
            check(name + ".unique" + i, seen[key] ? 1 : 0, 0);
            seen[key] = true;
        }
    }

    PanelWindow {
        id: win
        screen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
        anchors { top: true; left: true }
        margins { top: 40; left: 40 }
        implicitWidth: 760
        implicitHeight: 420
        color: Theme.background

        WlrLayershell.namespace: "forma-ambient-drag-lab"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        Rectangle {
            anchors.fill: parent
            color: Theme.background
        }

        Column {
            id: lab
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.margins: 24
            spacing: 16

            Text {
                text: "Ambient window strip · geometry / reorder"
                color: Theme.foreground
                font.family: Typography.family
                font.pixelSize: 17
                font.weight: Typography.semibold
            }

            Row {
                spacing: 16
                Repeater {
                    model: 5
                    delegate: Item {
                        required property int index
                        width: Metrics.workspaceCapsuleMaxApps > 0
                                ? 20 + index * 34 : 20
                        height: 52
                        AmbientWindowStrip {
                            id: widthStrip
                            width: implicitWidth
                            height: Metrics.capsuleHeight
                            windows: root.subset(index + 1)
                            maxWidth: 100000
                            activeContent: true
                            Component.onCompleted: root.widthStrips[index] = widthStrip
                        }
                        Text {
                            anchors.top: parent.top
                            anchors.topMargin: 30
                            text: (index + 1) + " · " + widthStrip.implicitWidth
                            color: Theme.foregroundMuted
                            font.family: Typography.family
                            font.pixelSize: 10
                        }
                    }
                }
            }

            Row {
                spacing: 16
                Column {
                    spacing: 6
                    Text {
                        text: "idle · 4 windows"
                        color: Theme.foregroundMuted
                        font.family: Typography.family
                        font.pixelSize: 10
                    }
                    AmbientWindowStrip {
                        id: idleStrip
                        width: implicitWidth
                        height: Metrics.capsuleHeight
                        windows: root.subset(4)
                        focusedAddress: "w2"
                        maxWidth: 100000
                        activeContent: true
                    }
                }
                Column {
                    spacing: 6
                    Text {
                        text: "reorder · w1 → slot 2"
                        color: Theme.foregroundMuted
                        font.family: Typography.family
                        font.pixelSize: 10
                    }
                    AmbientWindowStrip {
                        id: reorderStrip
                        width: implicitWidth
                        height: Metrics.capsuleHeight
                        windows: root.subset(4)
                        focusedAddress: "w3"
                        maxWidth: 100000
                        activeContent: true
                        dragSourceAddress: "w1"
                        reorderActive: true
                        reorderIndex: 2
                    }
                }
                Column {
                    spacing: 6
                    Text {
                        text: "outside rail · source hidden"
                        color: Theme.foregroundMuted
                        font.family: Typography.family
                        font.pixelSize: 10
                    }
                    AmbientWindowStrip {
                        id: outsideStrip
                        width: implicitWidth
                        height: Metrics.capsuleHeight
                        windows: root.subset(4)
                        focusedAddress: "w1"
                        maxWidth: 100000
                        activeContent: true
                        dragSourceAddress: "w1"
                        reorderActive: false
                        reorderIndex: -1
                    }
                }
            }

            Row {
                spacing: 16
                Row {
                    spacing: 6
                    WorkspaceCapsule { id: ws1; apps: root.subset(1) }
                    Text { text: ws1.implicitWidth; color: Theme.foregroundMuted; font.family: Typography.family; font.pixelSize: 10 }
                }
                Row {
                    spacing: 6
                    WorkspaceCapsule { id: ws5; apps: root.subset(5); ghost: true }
                    Text { text: ws5.implicitWidth; color: Theme.foregroundMuted; font.family: Typography.family; font.pixelSize: 10 }
                }
                Row {
                    spacing: 6
                    WorkspaceCapsule { id: ws0; apps: [] }
                    Text { text: ws0.implicitWidth; color: Theme.foregroundMuted; font.family: Typography.family; font.pixelSize: 10 }
                }
            }
        }

        Timer {
            interval: 900
            running: true
            onTriggered: {
                // 1. Capsule width contract: 27n - 1 for 1..5, 26 for empty.
                for (let n = 1; n <= 5; n++) {
                    const strip = root.widthStrips[n - 1];
                    check("width." + n, strip ? strip.implicitWidth : -1,
                          27 * n - 1);
                }
                check("ws1.width", ws1.implicitWidth, 26);
                check("ws5.width", ws5.implicitWidth, 134);
                check("ws5.ghost", ws5.opacity, Theme.opacityDragGhost);
                check("ws0.width", ws0.implicitWidth, 26);

                verifyStrip("idle", idleStrip, 107);
                for (let i = 0; i < 4; i++)
                    check("idle.tile" + i + ".visual", idleStrip.tileAt(i).visualIndex, i);

                // 2. Reorder: source hidden, remaining tiles shift, tray at
                // insertion 2, active backing follows focused w3 to slot 1.
                verifyStrip("reorder", reorderStrip, 107);
                check("reorder.sourceIndex", reorderStrip.sourceIndex, 0);
                check("reorder.insertion", reorderStrip.insertion, 2);
                check("reorder.tile0.opacity", reorderStrip.tileAt(0).opacity, 0);
                check("reorder.tile1.visual", reorderStrip.tileAt(1).visualIndex, 0);
                check("reorder.tile2.visual", reorderStrip.tileAt(2).visualIndex, 1);
                check("reorder.tile3.visual", reorderStrip.tileAt(3).visualIndex, 3);
                check("reorder.activeVisual", reorderStrip.activeVisualIndex, 1);
                check("reorder.unique", reorderStrip.tileAt(1).visualIndex !== reorderStrip.tileAt(2).visualIndex ? 1 : 0, 1);

                // 3. Outside the rail: no reorder and no tray, source still
                // hidden, the other tiles stay on their original grid.
                verifyStrip("outside", outsideStrip, 107);
                check("outside.reorder", outsideStrip.reorder ? 1 : 0, 0);
                check("outside.tile0.opacity", outsideStrip.tileAt(0).opacity, 0);
                for (let i = 1; i < 4; i++)
                    check("outside.tile" + i + ".visual", outsideStrip.tileAt(i).visualIndex, i);

                console.log("RESULT passes", root.passes, "failures", root.failures);
                lab.grabToImage(function(result) {
                    result.saveToFile("/tmp/opencode/ambient-drag-native.png");
                    Qt.quit();
                });
            }
        }
    }
}
