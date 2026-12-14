pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// DDC brightness through `focus-display` only (design: Brightness). Reads the
// `brightness` map from NightLight's status poll (no poll of its own) and
// sets with `focus-display brightness OUTPUT PERCENT`, at most one call per
// Theme.anim.brightnessCoalesce ms per monitor, latest value wins. Never call
// ddcutil or any DDC script.
Singleton {
    id: root

    // The companion reports at least one monitor.
    readonly property bool available: _available
    // Monitors with DDC brightness (real names; bar widgets pass their role).
    readonly property var monitors: ["DP-1", "HDMI-A-1"]
    // Current level / highest allowed level per monitor, 0..1, e.g.
    // { "DP-1": 0.6 }. Missing = unknown.
    readonly property var levels: _levels
    readonly property var limits: _limits

    // Emitted when a monitor's brightness changes: our own sets at once,
    // outside changes when a poll sees them (not for the first known value).
    signal adjusted(string monitor, real value)

    property bool _available: false
    property var _levels: ({})
    property var _limits: ({})
    // Last percent seen or set per monitor (baseline for outside changes).
    property var _base: ({})

    // Level of `monitor` 0..1, or -1 when unknown.
    function level(monitor: string): real {
        return _levels[monitor] ?? -1;
    }
    // Highest allowed level of `monitor` 0..1, or -1 when unknown.
    function limit(monitor: string): real {
        return _limits[monitor] ?? -1;
    }
    function known(monitor: string): bool {
        return level(monitor) >= 0 && limit(monitor) >= 0;
    }

    function setLevel(monitor: string, value: real): void {
        if (!known(monitor) || isNaN(value))
            return;
        const lim = Math.round(limit(monitor) * 100);
        const pct = Math.max(0, Math.min(lim, Math.round(value * 100)));
        const changed = Math.round(level(monitor) * 100) !== pct;
        const w = worker(monitor);
        if (!w)
            return;
        if (changed) {
            const l = Object.assign({}, _levels);
            l[monitor] = pct / 100;
            _levels = l;
            const b = Object.assign({}, _base);
            b[monitor] = pct;
            _base = b;
            adjusted(monitor, pct / 100);
        }
        // Send even when unchanged locally if nothing is in flight and the
        // wanted value differs from the device (cheap, and keeps it simple).
        if (changed)
            w.request(pct);
    }

    // Change by `delta` (bar scroll), from the queued level when there is one.
    function step(monitor: string, delta: real): void {
        if (!known(monitor))
            return;
        setLevel(monitor, level(monitor) + delta);
    }

    function worker(monitor: string): var {
        return workers.objectAt(monitors.indexOf(monitor));
    }

    function queued(monitor: string): bool {
        const w = worker(monitor);
        return w ? (w.pending >= 0 || w.busy) : false;
    }

    // Rebuild levels/limits from NightLight.status. `silent` names a monitor
    // whose change must not emit adjusted (its own set just finished).
    function refresh(silent: string): void {
        const b = NightLight.status.brightness;
        const src = (b !== null && typeof b === "object") ? b : {};
        const levels = {};
        const lims = {};
        const base = Object.assign({}, _base);
        for (const m of monitors) {
            const e = src[m];
            const p = e ? e.percent : null;
            const l = e ? e.limit : null;
            if (typeof l === "number")
                lims[m] = l / 100;
            if (typeof p !== "number") {
                delete base[m];
                continue;
            }
            if (queued(m) && m !== silent) {
                // Keep the local level while a set is queued or in flight.
                if (_levels[m] !== undefined)
                    levels[m] = _levels[m];
                else
                    levels[m] = p / 100;
                continue;
            }
            levels[m] = p / 100;
            const old = base[m];
            base[m] = p;
            if (m !== silent && old !== undefined && old !== p)
                adjusted(m, p / 100);
        }
        // A monitor with no usable limit cannot be set.
        _levels = levels;
        _limits = lims;
        _base = base;
        _available = Object.keys(src).length > 0;
    }

    Connections {
        target: NightLight
        function onStatusChanged(): void {
            root.refresh("");
        }
    }

    // One worker per monitor: wanted value, coalescing timer, process.
    Instantiator {
        id: workers
        model: root.monitors
        delegate: QtObject {
            id: w
            required property string modelData
            // Percent wanted next (-1 none) and a call in flight.
            property int pending: -1
            property bool busy: false

            function request(pct: int): void {
                pending = pct;
                if (!busy && !gate.running)
                    send();
            }

            function send(): void {
                const pct = pending;
                pending = -1;
                busy = true;
                wproc.exitSeen = false;
                wproc.command = [NightLight.command, "brightness", w.modelData, String(pct)];
                wproc.running = true;
                gate.restart();
            }

            function finished(code: int): void {
                busy = false;
                if (pending >= 0 && !gate.running)
                    send();
                else if (pending < 0)
                    Brightness.refresh(w.modelData);
            }

            property Timer gate: Timer {
                interval: Theme.anim.brightnessCoalesce
                onTriggered: {
                    if (w.pending >= 0 && !w.busy)
                        w.send();
                }
            }

            property Process proc: Process {
                id: wproc
                property bool exitSeen: false
                stdout: StdioCollector {
                    id: out
                }
                onExited: code => {
                    exitSeen = true;
                    if (out.text.trim() !== "")
                        NightLight.apply(out.text);
                    w.finished(code);
                }
                onRunningChanged: {
                    if (!running && !exitSeen) {
                        exitSeen = true;
                        w.finished(3);
                    }
                }
            }
        }
    }

    // Dev only (QS_DEBUG=1).
    IpcHandler {
        enabled: Quickshell.env("QS_DEBUG") === "1"
        target: "svc-brightness"

        function state(): string {
            return JSON.stringify({
                available: root.available,
                monitors: root.monitors,
                levels: root.levels,
                limits: root.limits,
                known: root.monitors.map(m => root.known(m))
            });
        }
        function set(monitor: string, value: real): void {
            root.setLevel(monitor, value);
        }
        function step(monitor: string, delta: real): void {
            root.step(monitor, delta);
        }
    }
}
