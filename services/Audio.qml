pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

// Output and input volume, devices, per-app streams, and the privacy state
// (mic or screen capture in use), all from Pipewire.
Singleton {
    id: root

    // Pipewire is connected and a default sink exists.
    readonly property bool ready: Pipewire.ready && sink !== null

    // Default output: volume 0..1 (may exceed 1 if the sink allows), mute.
    readonly property real volume: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : false
    // Default input (mic): volume 0..1, mute.
    readonly property real micVolume: source && source.audio ? source.audio.volume : 0
    readonly property bool micMuted: source && source.audio ? source.audio.muted : false

    // Default devices (PwNode or null) and all devices (lists of PwNode).
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var sinks: nodes.filter(n => !n.isStream && n.isSink && (n.type & PwNodeType.Audio))
    readonly property var sources: nodes.filter(n => !n.isStream && !n.isSink && (n.type & PwNodeType.Audio))
    // Per-app playback streams (PwNode list) for the mixer.
    readonly property var streams: nodes.filter(n => n.isStream && n.isSink && (n.type & PwNodeType.Audio))

    // Privacy: a stream is recording the mic / capturing the screen, and the
    // names of the apps doing it (for the bar dot's tooltip).
    readonly property bool micInUse: micStreams.length > 0
    readonly property var micApps: appNames(micStreams)
    readonly property bool screenShared: screenSources.length > 0
    readonly property var screenApps: screenSources.length === 0 ? [] : (screenClients.length > 0 ? appNames(screenClients) : appNames(screenSources))

    // Emitted when the default output volume/mute ("volume") or the mic mute
    // ("mic") changes, from the shell or from outside (keys, wpctl). Not on
    // startup. The OSD listens to this.
    signal adjusted(string kind)

    function setVolume(value: real): void {
        if (sink && sink.audio)
            sink.audio.volume = Math.max(0, Math.min(1, value));
    }
    // Change the output volume by `delta` (e.g. 0.05 for the bar scroll).
    function changeVolume(delta: real): void {
        setVolume(volume + delta);
    }
    function toggleMute(): void {
        if (sink && sink.audio)
            sink.audio.muted = !sink.audio.muted;
    }
    function setMicVolume(value: real): void {
        if (source && source.audio)
            source.audio.volume = Math.max(0, Math.min(1, value));
    }
    function toggleMicMute(): void {
        if (source && source.audio)
            source.audio.muted = !source.audio.muted;
    }
    function setDefaultSink(node): void {
        Pipewire.preferredDefaultAudioSink = node;
    }
    function setDefaultSource(node): void {
        Pipewire.preferredDefaultAudioSource = node;
    }
    function setStreamVolume(node, value: real): void {
        if (node && node.audio)
            node.audio.volume = Math.max(0, Math.min(1, value));
    }
    function toggleStreamMute(node): void {
        if (node && node.audio)
            node.audio.muted = !node.audio.muted;
    }

    // All Pipewire nodes (re-evaluated when nodes come and go).
    readonly property var nodes: listOf(Pipewire.nodes)
    // Streams recording audio, minus the shell's own and monitor streams.
    readonly property var micStreams: nodes.filter(n => n.isStream && !n.isSink && (n.type & PwNodeType.Audio) && !isOwnOrMonitor(n))
    // Screencast producers (portal) and the clients that consume them.
    readonly property var screenSources: nodes.filter(n => (n.type & PwNodeType.Stream) && (n.type & PwNodeType.Video) && n.properties["media.class"] === "Stream/Output/Video")
    readonly property var screenClients: nodes.filter(n => (n.type & PwNodeType.Stream) && (n.type & PwNodeType.Video) && n.properties["media.class"] === "Stream/Input/Video")

    // Last seen default-output / mic state, to tell real changes from a
    // device switch or the first read. NaN = not captured yet.
    property real _lastVolume: NaN
    property bool _lastMuted: false
    property bool _lastMicMuted: false
    property real _micBase: NaN

    // The items of a Pipewire object model, as a plain list.
    function listOf(model: var): var {
        return model.values;
    }

    function isOwnOrMonitor(n): bool {
        const p = n.properties;
        if (p["stream.monitor"] === "true" || p["application.process.binary"] === "quickshell" || p["application.name"] === "quickshell")
            return true;
        const name = "" + p["node.name"] + p["media.name"];
        return name.toLowerCase().includes("peak");
    }

    function appNames(list): var {
        const out = [];
        for (const n of list) {
            const p = n.properties;
            const name = p["application.name"] || n.description || n.name;
            if (out.indexOf(name) < 0)
                out.push(name);
        }
        return out;
    }

    // Capture the baseline once the node's audio is valid; real changes are
    // compared to it afterwards.
    function rebase(): void {
        if (sink && sink.ready && sink.audio) {
            _lastVolume = sink.audio.volume;
            _lastMuted = sink.audio.muted;
        } else {
            _lastVolume = NaN;
        }
        if (source && source.ready && source.audio) {
            _micBase = 1;
            _lastMicMuted = source.audio.muted;
        } else {
            _micBase = NaN;
        }
    }

    function checkOut(): void {
        if (isNaN(_lastVolume)) {
            rebase();
            return;
        }
        const v = sink.audio.volume;
        const m = sink.audio.muted;
        if (Math.abs(v - _lastVolume) > 0.0001 || m !== _lastMuted) {
            _lastVolume = v;
            _lastMuted = m;
            Qt.callLater(adjusted, "volume");
        }
    }

    function checkMic(): void {
        if (isNaN(_micBase)) {
            rebase();
            return;
        }
        const m = source.audio.muted;
        if (m !== _lastMicMuted) {
            _lastMicMuted = m;
            Qt.callLater(adjusted, "mic");
        }
    }

    onSinkChanged: rebase()
    onSourceChanged: rebase()

    // Bind what we read: the default devices, plus the playback streams for
    // the mixer.
    PwObjectTracker {
        objects: [root.sink, root.source].concat(root.streams).filter(n => n)
    }

    Connections {
        target: root.sink
        function onReadyChanged() {
            root.rebase();
        }
    }
    Connections {
        target: root.source
        function onReadyChanged() {
            root.rebase();
        }
    }
    Connections {
        target: root.sink ? root.sink.audio : null
        function onVolumeChanged() {
            root.checkOut();
        }
        function onMutedChanged() {
            root.checkOut();
        }
    }
    Connections {
        target: root.source ? root.source.audio : null
        function onMutedChanged() {
            root.checkMic();
        }
    }

    // Dev-only: JSON of the public state, for tests (QS_DEBUG=1).
    IpcHandler {
        enabled: Quickshell.env("QS_DEBUG") === "1"
        target: "svc-audio"

        function state(): string {
            const nm = n => n ? n.name : null;
            const nms = l => l.map(n => n.name + " | " + n.description);
            return JSON.stringify({
                ready: root.ready,
                volume: root.volume,
                muted: root.muted,
                micVolume: root.micVolume,
                micMuted: root.micMuted,
                sink: nm(root.sink),
                source: nm(root.source),
                sinks: nms(root.sinks),
                sources: nms(root.sources),
                streams: nms(root.streams),
                micInUse: root.micInUse,
                micApps: root.micApps,
                screenShared: root.screenShared,
                screenApps: root.screenApps,
                osd: {
                    shown: OsdState.shown,
                    kind: OsdState.kind,
                    value: OsdState.value,
                    muted: OsdState.muted
                }
            });
        }
    }
}
