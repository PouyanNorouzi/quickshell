pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Night light through `focus-display` only (design: Night light): polls
// `focus-display status --json` every Theme.anim.nightLightPoll ms and runs
// `focus-display night-light on|off`. Never calls `hyprctl hyprsunset`. The
// tile follows the polled status, never remembered state.
//
// Dev only: env QS_FOCUS_DISPLAY overrides the command path (default
// /usr/local/bin/focus-display), to test against a fake script.
Singleton {
    id: root

    readonly property string command: Quickshell.env("QS_FOCUS_DISPLAY") || "/usr/local/bin/focus-display"

    // The companion runs and Hyprsunset is reachable (false if the command is missing).
    property bool available: false
    // JSON `night_light`: "off", "manual", "wind_down" or "bedtime".
    property string state: "off"
    // JSON `phase`: "day", "wind_down", "bedtime" ("" for null, which acts like "day").
    property string phase: ""
    // Applied colour temperature in kelvin, 0 when neutral.
    property int temperature: 0
    // Night light is on (any state but "off").
    readonly property bool active: state !== "off"
    // A calendar preset is active: the tile is read-only (click, Enter/Space
    // and N do nothing).
    readonly property bool readOnly: state === "wind_down" || state === "bedtime"
    // Tile sub-label for the read-only state, e.g. "Following bedtime".
    readonly property string hint: state === "wind_down" ? "Following wind-down" : state === "bedtime" ? "Following bedtime" : ""
    // A night-light command is running.
    property bool busy: false
    // Last parsed status object ({} when unreadable or unavailable). Brightness
    // reads it; it also passes the JSON printed by its sets to apply().
    property var status: ({})

    // Turn night light on or off (prefer this over toggle). No-op while
    // readOnly, unavailable or busy.
    function setOn(value: bool): void {
        if (!available || readOnly || busy || changer.running)
            return;
        busy = true;
        changer.exitSeen = false;
        changer.command = [command, "night-light", value ? "on" : "off"];
        changer.running = true;
    }

    // Apply one line of status JSON; anything else means unavailable.
    function apply(text: string): void {
        let j = null;
        try {
            j = JSON.parse(text.trim().split("\n")[0]);
        } catch (e) {
            j = null;
        }
        if (j === null || typeof j !== "object" || j.available !== true) {
            available = false;
            state = "off";
            phase = "";
            temperature = 0;
            status = {};
            return;
        }
        status = j;
        available = true;
        state = j.night_light ?? "off";
        phase = j.phase ?? "";
        temperature = j.temperature ?? 0;
    }

    function poll(): void {
        if (!poller.running && !changer.running) {
            poller.exitSeen = false;
            poller.running = true;
        }
    }

    Process {
        id: poller
        command: [root.command, "status", "--json"]
        // An exit was reported (false after a failed start, e.g. missing command).
        property bool exitSeen: false
        stdout: StdioCollector {
            id: pollOut
        }
        onExited: code => {
            exitSeen = true;
            root.apply(code === 0 ? pollOut.text : "");
        }
        onRunningChanged: {
            if (!running && !exitSeen)
                root.apply("");
        }
    }

    // Runs `night-light on|off`. Exit 0 applied; 1 companion unreachable (no
    // retry, the next poll corrects); 2 refused, calendar preset; 3 not
    // applied (retry safe, but we do not retry automatically). The JSON it
    // prints redraws the tile at once, except after 1/2/3 where the printed
    // status is also valid JSON and is applied too.
    Process {
        id: changer
        property bool exitSeen: false
        stdout: StdioCollector {
            id: changeOut
        }
        onRunningChanged: {
            if (!running && !exitSeen) {
                root.busy = false;
                root.apply("");
            }
        }
        onExited: code => {
            exitSeen = true;
            root.busy = false;
            if (changeOut.text.trim() !== "")
                root.apply(changeOut.text);
            else if (code === 1)
                root.available = false;
            // Always re-read the real status afterwards.
            root.poll();
        }
    }

    Timer {
        interval: Theme.anim.nightLightPoll
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.poll()
    }

    // Dev only (QS_DEBUG=1): `state` prints the public properties as JSON;
    // `set on|off` calls setOn.
    IpcHandler {
        enabled: Quickshell.env("QS_DEBUG") === "1"
        target: "svc-nightlight"

        function state(): string {
            return JSON.stringify({
                available: root.available,
                state: root.state,
                phase: root.phase,
                temperature: root.temperature,
                active: root.active,
                readOnly: root.readOnly,
                hint: root.hint,
                busy: root.busy
            });
        }
        function set(value: bool): void {
            root.setOn(value);
        }
    }
}
