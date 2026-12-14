pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

// The current media player for the bar title, the media card and the
// control center.
Singleton {
    id: root

    // An MPRIS player exists. Hide every media UI when false.
    readonly property bool available: player !== null
    // The chosen MprisPlayer (playing one first), or null.
    readonly property var player: _chosen
    readonly property string title: player ? player.trackTitle : ""
    readonly property string artist: player ? player.trackArtist : ""
    readonly property string album: player ? player.trackAlbum : ""
    // Cover art URL ("" when none).
    readonly property string artUrl: player ? player.trackArtUrl : ""
    readonly property bool playing: player ? player.isPlaying : false
    // Position and length in seconds (length 0 when unknown).
    readonly property real position: player && player.positionSupported ? player.position : 0
    readonly property real length: player && player.lengthSupported ? player.length : 0
    readonly property bool canPlay: player ? player.canTogglePlaying : false
    readonly property bool canNext: player ? player.canGoNext : false
    readonly property bool canPrevious: player ? player.canGoPrevious : false

    function playPause(): void {
        if (player && player.canTogglePlaying)
            player.togglePlaying();
    }
    function next(): void {
        if (player && player.canGoNext)
            player.next();
    }
    function previous(): void {
        if (player && player.canGoPrevious)
            player.previous();
    }

    // The chosen player. Sticky: it only changes when it disappears or when
    // another player starts playing and it is not playing itself.
    property var _chosen: null

    // The model of players, and its items as a plain list.
    readonly property var playersModel: Mpris.players
    // playerctld is left out: it is a proxy that mirrors the active player
    // (duplicates it, or sits there with "NoActivePlayer").
    function listOf(model: var): var {
        return model.values.filter(p => p.dbusName !== "org.mpris.MediaPlayer2.playerctld");
    }

    function repick(): void {
        const list = listOf(playersModel);
        if (_chosen && list.indexOf(_chosen) >= 0 && _chosen.isPlaying)
            return;
        const playingOne = list.find(p => p.isPlaying);
        if (playingOne) {
            _chosen = playingOne;
        } else if (!_chosen || list.indexOf(_chosen) < 0) {
            _chosen = list.length > 0 ? list[0] : null;
        }
    }

    Connections {
        target: root.playersModel
        function onValuesChanged() {
            Media.repick();
        }
    }

    // One watcher per player for play/pause changes.
    Instantiator {
        model: Media.listOf(Mpris.players)
        delegate: Connections {
            required property var modelData
            target: modelData
            function onIsPlayingChanged() {
                Media.repick();
            }
        }
    }

    // Mpris does not push the position; poke it once a second, only while
    // something plays.
    Timer {
        interval: 1000
        repeat: true
        running: root.playing
        onTriggered: root.player.positionChanged()
    }

    Component.onCompleted: repick()

    // Dev-only: JSON of the public state, for tests (QS_DEBUG=1).
    IpcHandler {
        enabled: Quickshell.env("QS_DEBUG") === "1"
        target: "svc-media"

        function state(): string {
            return JSON.stringify({
                available: root.available,
                player: root.player ? root.player.identity + " | " + root.player.dbusName : null,
                players: Media.listOf(Mpris.players).map(p => p.dbusName + (p.isPlaying ? " (playing)" : "")),
                title: root.title,
                artist: root.artist,
                album: root.album,
                artUrl: root.artUrl,
                playing: root.playing,
                position: root.position,
                length: root.length,
                canPlay: root.canPlay,
                canNext: root.canNext,
                canPrevious: root.canPrevious
            });
        }
    }
}
