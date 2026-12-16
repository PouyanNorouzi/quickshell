pragma Singleton

import QtQuick
import Quickshell
// qmllint cannot load the umbrella module Quickshell.Hyprland (its qmltypes is
// empty); the submodule that exports `Hyprland` works for lint and runtime.
import Quickshell.Hyprland._Ipc

// Which screens get a shell, what role each plays, and which one has focus.
// Dev env vars (see tools/README.md):
//   QS_SCREENS       comma list of screen names; only these get windows.
//                    Unset: every screen except the hidden QS-TEST-* test
//                    monitors, so the live shell ignores them.
//   QS_SCREEN_ROLES  "NAME=ROLE,..." so a headless screen acts like a real
//                    one, e.g. QS-TEST-COMPACT=HDMI-A-1.
//   QS_FAKE_FULLSCREEN  comma list of screen names that report a fullscreen
//                    window (read once; for testing the fullscreen host).
Singleton {
    id: root

    // Role name of the screen that gets the compact bar.
    readonly property string compactRole: "HDMI-A-1"

    // Name prefix of the headless monitors made by tools/headless.sh.
    readonly property string testPrefix: "QS-TEST-"

    readonly property var allowed: (Quickshell.env("QS_SCREENS") || "").split(",").filter(s => s !== "")

    readonly property var roles: {
        const m = {};
        for (const p of (Quickshell.env("QS_SCREEN_ROLES") || "").split(",")) {
            const kv = p.split("=");
            if (kv.length === 2)
                m[kv[0]] = kv[1];
        }
        return m;
    }

    // Screens that get a shell (all but QS-TEST-* unless QS_SCREENS is set).
    readonly property var list: Quickshell.screens.filter(s => root.allowed.length === 0 ? !s.name.startsWith(root.testPrefix) : root.allowed.includes(s.name))

    // The shell screen with Hyprland's focused monitor. Matched by name, then
    // by role (so a headless test screen stands in for DP-1), else the first.
    readonly property ShellScreen focused: {
        const m = Hyprland.focusedMonitor;
        const name = m ? m.name : "";
        return list.find(s => s.name === name) ?? list.find(s => roleOf(s) === name) ?? list[0] ?? null;
    }

    // Dev override: screens that pretend to have a fullscreen window.
    readonly property var fakeFullscreen: (Quickshell.env("QS_FAKE_FULLSCREEN") || "").split(",").filter(s => s !== "")

    // The screen's active workspace has a fullscreen window. The overlay is
    // on the Top layer, under fullscreen windows, so panels must not open
    // there (they would be hidden but hold the keyboard).
    function hasFullscreen(screen: ShellScreen): bool {
        if (screen && fakeFullscreen.includes(screen.name))
            return true;
        const m = screen ? Hyprland.monitorFor(screen) : null;
        return m?.activeWorkspace?.hasFullscreen ?? false;
    }

    // Real monitor name this screen acts as ("DP-1", "HDMI-A-1", or its own name).
    function roleOf(screen: ShellScreen): string {
        return screen ? (roles[screen.name] ?? screen.name) : "";
    }

    // True for the screen that shows the compact bar.
    function isCompact(screen: ShellScreen): bool {
        return roleOf(screen) === compactRole;
    }
}
