import QtQuick
import Quickshell

Scope {
    id: root

    property string popup: ""
    property string popupScreen: ""
    property real popupAnchorX: -1
    property var trayContextItem: null
    property point trayContextPosition: Qt.point(0, 0)
    property bool launcherOpen: false
    property string launcherScreen: ""

    function openPopup(name: string, screenName: string, anchorX: real): void {
        if (!name || !screenName) return
        launcherOpen = false
        launcherScreen = ""
        popup = name
        popupScreen = screenName
        popupAnchorX = anchorX
        trayContextItem = null
    }

    function closeTrayMenu(): void {
        trayContextItem = null
    }

    function openTrayMenu(item: var, screenName: string, anchorX: real, position: point): void {
        if (!item || !screenName) return
        openPopup("tray", screenName, anchorX)
        trayContextItem = item
        trayContextPosition = position
    }

    function togglePopup(name: string, screenName: string, anchorX: real): void {
        if (popup === name && popupScreen === screenName) {
            closePopup()
        } else {
            openPopup(name, screenName, anchorX)
        }
    }

    function closePopup(): void {
        popup = ""
        popupScreen = ""
        popupAnchorX = -1
        trayContextItem = null
    }

    function openLauncher(screenName: string): void {
        if (!screenName) return
        closePopup()
        launcherScreen = screenName
        launcherOpen = true
    }

    function closeLauncher(): void {
        launcherOpen = false
        launcherScreen = ""
    }

    function toggleLauncher(screenName: string): void {
        if (launcherOpen) closeLauncher()
        else openLauncher(screenName)
    }
}
