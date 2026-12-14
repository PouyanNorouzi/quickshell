pragma Singleton

import QtQuick
import Quickshell

// STUB (wave 2 fills it in from Quickshell.Hyprland). Workspaces and the
// active window for the bar.
//
// Workspace entries are plain objects:
//   { id: int, name: string, icon: string (Nerd Font glyph from
//     Theme.workspaceIcons / workspaceIconOther / workspaceIconUrgent),
//     active: bool (shown on its monitor), focused: bool (on the focused
//     monitor), urgent: bool, hasWindows: bool }
// Rule (design, Bar): workspaces 1-5, plus any higher one that has windows.
// Per monitor, like Waybar's "all-outputs": false.
Singleton {
    id: root

    // Title of the focused window ("" when none).
    readonly property string activeTitle: ""
    // App id / class of the focused window, for its icon ("" when none).
    readonly property string activeAppId: ""
    // Icon path for the focused window's app ("" when unknown).
    readonly property string activeIcon: ""
    // Name of Hyprland's focused monitor.
    readonly property string focusedMonitor: ""

    // Workspace entries for the bar on `monitor` (a real monitor name such as
    // "DP-1"; bar widgets pass their screen's role). Reactive when bound.
    function workspacesOn(monitor: string): var {
        return [];
    }

    // Switch to workspace `id`.
    function activate(id: int): void {
    }
}
