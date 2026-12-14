pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Read-only status of the `focus` blocker from
// `/usr/local/bin/focus status --json`, polled every Theme.anim.focusPoll ms.
// There is never a function that turns focus on or off.
Singleton {
    id: root

    // Status text, e.g. "Deep work until 3:30 PM" or "Open, locks 4:00 PM".
    property string text: ""
    // "locked", "open" or "unavailable" (JSON field `class`).
    property string cls: "unavailable"
    // Full status line (JSON field `tooltip`).
    property string tooltip: ""
    // Title of the current focus block for the control center card
    // ("Focus locked · <title>"). Taken from a JSON `title` field if focus
    // ever prints one; "" today.
    property string title: ""
    // The text contains "· degraded": the icon turns warning.
    readonly property bool degraded: text.indexOf("· degraded") >= 0
    readonly property bool locked: cls === "locked"
    // False when unavailable: hide the module and the card.
    readonly property bool visible: cls !== "unavailable"

    function _unavailable(): void {
        text = "";
        cls = "unavailable";
        tooltip = "";
        title = "";
    }

    function _parse(raw: string): void {
        try {
            const j = JSON.parse(raw);
            if (j === null || typeof j !== "object" || typeof j.class !== "string" || j.class === "") {
                _unavailable();
                return;
            }
            text = String(j.text ?? "");
            cls = j.class;
            tooltip = String(j.tooltip ?? "");
            title = typeof j.title === "string" ? j.title : "";
        } catch (e) {
            _unavailable();
        }
    }

    Process {
        id: proc
        // QS_FOCUS_BIN overrides the binary (dev only, to test a missing one).
        command: [Quickshell.env("QS_FOCUS_BIN") || "/usr/local/bin/focus", "status", "--json"]
        property bool exitSeen: false
        stdout: StdioCollector {
            id: out
        }
        // A binary that fails to start never emits exited.
        onRunningChanged: {
            if (!running && !exitSeen)
                root._unavailable();
        }
        onExited: (code, status) => {
            exitSeen = true;
            if (code === 0)
                root._parse(out.text);
            else
                root._unavailable();
        }
    }

    // Skips a tick while the previous call still runs (no overlap).
    Timer {
        interval: Theme.anim.focusPoll
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: {
            if (!proc.running) {
                proc.exitSeen = false;
                proc.running = true;
            }
        }
    }

    // Dev only: JSON of all public state, for tests (QS_DEBUG=1).
    IpcHandler {
        enabled: Quickshell.env("QS_DEBUG") === "1"
        target: "svc-focus"

        function state(): string {
            return JSON.stringify({
                text: root.text,
                cls: root.cls,
                tooltip: root.tooltip,
                title: root.title,
                degraded: root.degraded,
                locked: root.locked,
                visible: root.visible
            });
        }
    }
}
