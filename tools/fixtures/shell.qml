pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.components

ShellRoot {
    id: root

    property color accent: Theme.frame

    // QS_SCREENS: comma separated names; empty = all screens.
    readonly property var allowed: (Quickshell.env("QS_SCREENS") || "").split(",").filter(s => s !== "")

    // QS_SCREEN_ROLES: "NAME=ROLE_SCREEN,..." (unused by fixture beyond parsing).
    readonly property var roles: {
        const m = {};
        for (const p of (Quickshell.env("QS_SCREEN_ROLES") || "").split(",")) {
            const kv = p.split("=");
            if (kv.length === 2)
                m[kv[0]] = kv[1];
        }
        return m;
    }

    IpcHandler {
        target: "test"

        function setColor(c: string): void {
            root.accent = c;
        }
    }

    Variants {
        model: Quickshell.screens.filter(s => root.allowed.length === 0 || root.allowed.includes(s.name))

        PanelWindow {
            required property var modelData
            screen: modelData
            anchors {
                top: true
                left: true
                right: true
            }
            implicitHeight: Theme.stripHeight
            color: root.accent
        }
    }
}
