pragma Singleton

import QtQuick
import Quickshell
import qs.config

// What the OSD shows and whether it is up. The Osd module only renders this;
// it exists only on the focused screen, so the state and the hide timer live
// here. Wave 2 wires the triggers (Audio.adjusted, Brightness.adjusted) to
// show().
Singleton {
    id: root

    // The OSD is up. Hides Theme.anim.osdHide ms after the last show().
    readonly property bool shown: hideTimer.running
    // "volume", "mic" or "brightness".
    property string kind: "volume"
    // 0..1 for volume and brightness (unused for mic).
    property real value: 0
    // Volume or mic muted (mic shows only the icon, in alert while muted).
    property bool muted: false
    // Monitor for kind "brightness" (real name, e.g. "DP-1").
    property string monitor: ""

    // Show (or update) the OSD and restart the hide timer.
    function show(kind: string, value: real, muted: bool, monitor: string): void {
        root.kind = kind;
        root.value = value;
        root.muted = muted;
        root.monitor = monitor;
        hideTimer.restart();
    }

    function hide(): void {
        hideTimer.stop();
    }

    Timer {
        id: hideTimer
        interval: Theme.anim.osdHide
    }
}
