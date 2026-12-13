pragma Singleton

import QtQuick
import Quickshell

// STUB. DDC brightness through `focus-display` only (design: Brightness).
// The read/set commands do not exist yet, so `available` stays false and
// every brightness control is shown disabled. Never call ddcutil or any DDC
// script. Once the set command exists: at most one call per
// Theme.anim.brightnessCoalesce ms per monitor.
Singleton {
    id: root

    // focus-display can read and set brightness.
    readonly property bool available: false
    // Monitors with DDC brightness (real names; bar widgets pass their role).
    readonly property var monitors: ["DP-1", "HDMI-A-1"]
    // Current level per monitor, 0..1, e.g. { "DP-1": 0.6 }. Missing = unknown.
    readonly property var levels: ({})

    // Emitted when a monitor's brightness changes (from anywhere). The OSD
    // listens to this.
    signal adjusted(string monitor, real value)

    // Level of `monitor` 0..1, or -1 when unknown.
    function level(monitor: string): real {
        return levels[monitor] ?? -1;
    }
    function setLevel(monitor: string, value: real): void {
    }
    // Change by `delta` (bar scroll).
    function step(monitor: string, delta: real): void {
    }
}
