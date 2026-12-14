pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// Normalized view over MPRIS. A player is selected deterministically:
// the playing player first, otherwise the first available player.
Singleton {
    id: root

    readonly property var players: Mpris.players.values || []

    readonly property var player: {
        const list = root.players;
        for (let i = 0; i < list.length; i++) {
            if (list[i].isPlaying)
                return list[i];
        }
        return list.length > 0 ? list[0] : null;
    }

    readonly property bool hasPlayer: player !== null
    readonly property bool isPlaying: player !== null && player.isPlaying
    readonly property string title: {
        if (!player)
            return "";
        const candidate = player.trackTitle || player.trackArtist || player.identity;
        return candidate && candidate.length > 0 ? candidate : "";
    }
    readonly property string subtitle: {
        if (!player)
            return "";
        return player.trackArtist && player.trackArtist !== title ? player.trackArtist : "";
    }
    readonly property string artUrl: player ? (player.trackArtUrl || "") : ""
    readonly property bool canControl: player !== null && player.canControl
    readonly property bool canPrevious: player !== null && player.canGoPrevious
    readonly property bool canNext: player !== null && player.canGoNext

    function togglePlaying() {
        if (player && player.canTogglePlaying)
            player.togglePlaying();
    }

    function previous() {
        if (player && player.canGoPrevious)
            player.previous();
    }

    function next() {
        if (player && player.canGoNext)
            player.next();
    }
}
