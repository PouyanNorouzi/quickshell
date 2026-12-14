pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland._Ipc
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
    readonly property bool screenShared: monitorShares + windowShares > 0
    // Hyprland does not say which app shares, only monitor or window: the
    // list holds "Screen" and/or "Window" labels, one per running share kind.
    readonly property var screenApps: {
        const out = [];
        if (monitorShares > 0)
            out.push("Screen");
        if (windowShares > 0)
            out.push("Window");
        return out;
    }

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
    readonly property var micStreams: captureStreams.filter(n => !isOwnOrMonitor(n))
    // Running screencasts by kind, counted from Hyprland's `screencast`
    // events (`screencast>>STATE,TYPE`, e.g. `1,region` / `0,region`: STATE 1
    // start / 0 stop, TYPE "window" for a window share, anything else
    // ("monitor", "region") counts as screen). Hyprland also sends a
    // `screencastv2` twin with the monitor name appended; only `screencast`
    // is counted so a share is not counted twice. Pipewire cannot tell: a video stream node shows up
    // as an untracked node with no properties. A share already running when
    // the shell starts is not seen (Hyprland has no query for it).
    property int monitorShares: 0
    property int windowShares: 0
    // Capture streams (audio in); bound below so their properties are valid.
    readonly property var captureStreams: nodes.filter(n => n.isStream && !n.isSink && (n.type & PwNodeType.Audio))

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

    // Emit on the next tick so bindings (volume, muted) are updated before
    // listeners read them; one pending flag per kind so none is lost.
    property bool _pendingVolume: false
    property bool _pendingMic: false
    function queueAdjusted(kind: string): void {
        if (kind === "mic" ? _pendingMic : _pendingVolume)
            return;
        if (kind === "mic")
            _pendingMic = true;
        else
            _pendingVolume = true;
        Qt.callLater(() => {
            if (kind === "mic")
                _pendingMic = false;
            else
                _pendingVolume = false;
            adjusted(kind);
        });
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
            queueAdjusted("volume");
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
            queueAdjusted("mic");
        }
    }

    onSinkChanged: rebase()
    onSourceChanged: rebase()

    // Bind what we read: the default devices, plus the playback streams for
    // the mixer.
    PwObjectTracker {
        objects: [root.sink, root.source].concat(root.streams, root.captureStreams).filter(n => n)
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "screencast")
                return;
            const parts = event.data.split(",");
            const d = parts[0] === "1" ? 1 : -1;
            if (parts[1] === "window")
                root.windowShares = Math.max(0, root.windowShares + d);
            else
                root.monitorShares = Math.max(0, root.monitorShares + d);
        }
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
