import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.theme
import qs.services
import qs.modules.bar.components

ShellRoot {
    id: root

    readonly property var screen: {
        const screens = Quickshell.screens || [];
        for (let i = 0; i < screens.length; i++) {
            if (AppService.runningWindowsFor(screens[i]).length > 0)
                return screens[i];
        }
        return screens.length > 0 ? screens[0] : null;
    }
    readonly property var windows: screen ? AppService.runningWindowsFor(screen) : []

    function repeatTo(list, n) {
        if (!list || list.length === 0)
            return [];
        const out = [];
        for (let i = 0; i < n; i++)
            out.push(list[i % list.length]);
        return out;
    }

    PanelWindow {
        id: win

        screen: root.screen
        anchors { top: true; left: true }
        margins { top: 40; left: 40 }
        implicitWidth: 1000
        implicitHeight: 560
        color: Theme.background

        WlrLayershell.namespace: "forma-capsule-lab"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        Item {
            id: lab
            anchors.fill: parent
            width: parent.width
            height: parent.height

            Rectangle {
                anchors.fill: parent
                color: Theme.background
            }

            Column {
                anchors.fill: parent
                anchors.margins: 24
                spacing: 14

                Text {
                    text: "Workspace capsule · native"
                    color: Theme.foreground
                    font.family: Typography.family
                    font.pixelSize: 18
                    font.weight: Typography.semibold
                }

                Text {
                    text: "1× / 4× · ghost 70 % · текущих окон: "
                          + root.windows.length
                    color: Theme.foregroundMuted
                    font.family: Typography.family
                    font.pixelSize: 11
                }

                Row {
                    spacing: 28

                    Column {
                        spacing: 6

                        WorkspaceCapsule {
                            id: full
                            apps: root.repeatTo(root.windows, 5)
                        }

                        Text {
                            text: "5 · " + full.implicitWidth + " px"
                            color: Theme.foregroundMuted
                            font.family: Typography.family
                            font.pixelSize: 10
                        }
                    }

                    Column {
                        spacing: 6

                        WorkspaceCapsule { apps: [] }

                        Text {
                            text: "empty · 26 px"
                            color: Theme.foregroundMuted
                            font.family: Typography.family
                            font.pixelSize: 10
                        }
                    }

                    Column {
                        spacing: 6

                        WorkspaceCapsule { apps: root.repeatTo(root.windows, 1) }

                        Text {
                            text: "1 · 26 px"
                            color: Theme.foregroundMuted
                            font.family: Typography.family
                            font.pixelSize: 10
                        }
                    }
                }

                Item {
                    width: full.implicitWidth * 4
                    height: Metrics.capsuleHeight * 4

                    WorkspaceCapsule {
                        anchors.centerIn: parent
                        apps: root.repeatTo(root.windows, 5)
                        scale: 4
                    }
                }

                Text {
                    text: "4× · реальные иконки"
                    color: Theme.foregroundMuted
                    font.family: Typography.family
                    font.pixelSize: 10
                }

                Row {
                    spacing: 14

                    WorkspaceCapsule {
                        apps: root.repeatTo(root.windows, 5)
                        ghost: true
                    }

                    Text {
                        text: "ghost 70 %"
                        color: Theme.foregroundMuted
                        font.family: Typography.family
                        font.pixelSize: 10
                    }
                }
            }
        }

        Timer {
            interval: 1400
            running: true
            onTriggered: {
                lab.grabToImage(function(result) {
                    if (result.saveToFile("/tmp/opencode/capsule-native.png"))
                        console.log("capsule-native saved");
                    else
                        console.log("capsule-native save failed");
                    Qt.quit();
                });
            }
        }
    }
}
