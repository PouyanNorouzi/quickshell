pragma Singleton

import QtQuick
import Quickshell

// STUB (wave 2 fills it in). Read-only status of the `focus` blocker from
// `/usr/local/bin/focus status --json`, polled every Theme.anim.focusPoll ms.
// There is never a function that turns focus on or off.
Singleton {
    id: root

    // Status text, e.g. "Deep work until 3:30 PM" or "Open, locks 4:00 PM".
    readonly property string text: ""
    // "locked", "open" or "unavailable" (JSON field `class`).
    readonly property string cls: "unavailable"
    // Full status line (JSON field `tooltip`).
    readonly property string tooltip: ""
    // Title of the current focus block for the control center card
    // ("Focus locked · <title>"); "" if focus does not report one.
    readonly property string title: ""
    // The text contains "· degraded": the icon turns warning.
    readonly property bool degraded: text.indexOf("· degraded") >= 0
    readonly property bool locked: cls === "locked"
    // False when unavailable: hide the module and the card.
    readonly property bool visible: cls !== "unavailable"
}
