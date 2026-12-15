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

    // Track progress. MPRIS Position is event-driven and may update only on
    // seek/track changes, so the service advances it with a light 250 ms
    // timer while playing and resynchronizes on every reported change.
    readonly property real trackLength: {
        if (!hasPlayer || !player.lengthSupported)
            return 0;
        const value = Number(player.length);
        return isFinite(value) && value > 0 ? value : 0;
    }
    readonly property real trackPosition: _position
    readonly property real progress: trackLength > 0
                                    ? Math.max(0, Math.min(1, _position / trackLength))
                                    : 0
    readonly property bool hasProgress: hasPlayer && player.positionSupported
                                        && trackLength > 0
    property real _position: 0
    property double _positionStamp: 0

    function syncPosition() {
        if (!hasPlayer || !player.positionSupported) {
            _position = 0;
            _positionStamp = 0;
            return;
        }
        const value = Number(player.position);
        _position = isFinite(value) && value > 0 ? value : 0;
        _positionStamp = Date.now();
    }

    function tickPosition() {
        if (!isPlaying || _positionStamp <= 0)
            return;
        const now = Date.now();
        _position += Math.max(0, now - _positionStamp) / 1000;
        _positionStamp = now;
        if (trackLength > 0 && _position > trackLength)
            _position = trackLength;
    }

    onPlayerChanged: syncPosition()

    Connections {
        target: root.player
        ignoreUnknownSignals: true
        function onPositionChanged() { root.syncPosition(); }
        function onLengthChanged() { root.syncPosition(); }
        function onTrackChanged() { root.syncPosition(); }
        function onPositionSupportedChanged() { root.syncPosition(); }
        function onLengthSupportedChanged() { root.syncPosition(); }
        function onIsPlayingChanged() {
            if (root.isPlaying)
                root.syncPosition();
            else
                root.tickPosition();
        }
    }

    Timer {
        interval: 250
        repeat: true
        running: root.isPlaying && root.hasPlayer
        onTriggered: root.tickPosition()
    }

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
