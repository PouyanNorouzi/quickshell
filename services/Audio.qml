pragma Singleton

import QtQuick
import Quickshell

// STUB (wave 2 fills it in from Quickshell.Services.Pipewire). Output and
// input volume, devices, per-app streams, and the privacy state (mic or
// screen capture in use).
Singleton {
    id: root

    // Pipewire is connected and a default sink exists.
    readonly property bool ready: false

    // Default output: volume 0..1 (may exceed 1 if the sink allows), mute.
    readonly property real volume: 0
    readonly property bool muted: false
    // Default input (mic): volume 0..1, mute.
    readonly property real micVolume: 0
    readonly property bool micMuted: false

    // Default devices (PwNode or null) and all devices (lists of PwNode).
    readonly property var sink: null
    readonly property var source: null
    readonly property var sinks: []
    readonly property var sources: []
    // Per-app playback streams (PwNode list) for the mixer.
    readonly property var streams: []

    // Privacy: a stream is recording the mic / capturing the screen, and the
    // names of the apps doing it (for the bar dot's tooltip).
    readonly property bool micInUse: false
    readonly property var micApps: []
    readonly property bool screenShared: false
    readonly property var screenApps: []

    // Emitted when the default output volume/mute ("volume") or the mic mute
    // ("mic") changes, from the shell or from outside (keys, wpctl). Not on
    // startup. The OSD listens to this.
    signal adjusted(string kind)

    function setVolume(value: real): void {
    }
    // Change the output volume by `delta` (e.g. 0.05 for the bar scroll).
    function changeVolume(delta: real): void {
    }
    function toggleMute(): void {
    }
    function setMicVolume(value: real): void {
    }
    function toggleMicMute(): void {
    }
    function setDefaultSink(node): void {
    }
    function setDefaultSource(node): void {
    }
    function setStreamVolume(node, value: real): void {
    }
    function toggleStreamMute(node): void {
    }
}
