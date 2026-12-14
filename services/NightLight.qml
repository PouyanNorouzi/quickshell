pragma Singleton

import QtQuick
import Quickshell

// STUB (wave 2 fills it in). Night light through `focus-display` only
// (design: Night light): polls `/usr/local/bin/focus-display status --json`
// every Theme.anim.nightLightPoll ms and runs `focus-display night-light
// on|off`. Never calls `hyprctl hyprsunset`. The tile follows the polled
// status, never remembered state.
Singleton {
    id: root

    // The companion runs and Hyprsunset is reachable (false if the command is missing).
    readonly property bool available: false
    // JSON `night_light`: "off", "manual", "wind_down" or "bedtime".
    readonly property string state: "off"
    // JSON `phase`: "day", "wind_down", "bedtime" ("" for null, which acts like "day").
    readonly property string phase: ""
    // Applied colour temperature in kelvin, 0 when neutral.
    readonly property int temperature: 0
    // Night light is on (any state but "off").
    readonly property bool active: state !== "off"
    // A calendar preset is active: the tile is read-only (click, Enter/Space
    // and N do nothing).
    readonly property bool readOnly: state === "wind_down" || state === "bedtime"
    // Tile sub-label for the read-only state, e.g. "Following bedtime".
    readonly property string hint: ""
    // A night-light command is running.
    readonly property bool busy: false

    // Turn night light on or off (prefer this over toggle). No-op while readOnly.
    function setOn(value: bool): void {
    }
}
