pragma Singleton

import QtQuick
import Quickshell

// STUB (wave 2 fills it in from Quickshell.Services.Mpris). The current
// media player for the bar title, the media card and the control center.
Singleton {
    id: root

    // An MPRIS player exists. Hide every media UI when false.
    readonly property bool available: false
    // The chosen MprisPlayer (playing one first), or null.
    readonly property var player: null
    readonly property string title: ""
    readonly property string artist: ""
    readonly property string album: ""
    // Cover art URL ("" when none).
    readonly property string artUrl: ""
    readonly property bool playing: false
    // Position and length in seconds (length 0 when unknown).
    readonly property real position: 0
    readonly property real length: 0
    readonly property bool canPlay: false
    readonly property bool canNext: false
    readonly property bool canPrevious: false

    function playPause(): void {
    }
    function next(): void {
    }
    function previous(): void {
    }
}
