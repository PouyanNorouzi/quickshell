pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
// qmllint cannot load the umbrella module Quickshell.Hyprland; this
// submodule exports `Hyprland` and works for lint and runtime.
import Quickshell.Hyprland._Ipc
import qs.config

// Workspaces and the active window for the bar, from Quickshell.Hyprland.
//
// Workspace entries are plain objects:
//   { id: int, name: string, icon: string (Nerd Font glyph from
//     Theme.workspaceIcons / workspaceIconOther / workspaceIconUrgent),
//     active: bool (shown on its monitor), focused: bool (on the focused
//     monitor), urgent: bool, hasWindows: bool }
//
// Which workspaces belong to which monitor (rule, matches Waybar today):
// Waybar runs with "all-outputs": false and no persistent workspaces, so it
// lists exactly the workspaces that exist on that output. The user's config
// only pins workspace 9 to HDMI-A-1; everything else is created wherever
// it is first used (DP-1 normally). So a monitor shows:
//   - every workspace Hyprland currently has on that monitor, if its id is
//     <= 5 (always) or > 5 (only with windows, or when it is the monitor's
//     active one, so an empty ws 9 on HDMI-A-1 stays visible);
//   - plus, on DP-1 only, any of 1-5 that does not exist yet (the design
//     says 1-5 are always shown; DP-1 is the home of unpinned ones).
// A workspace that moves monitors moves with it. Headless test monitors are
// mapped to their role with QS_SCREEN_ROLES, via Screens.roles.
Singleton {
    id: root

    // Quickshell only learns the active window from focus events, so right
    // after start activeToplevel is unset. Until the first such event, use the
    // most recently focused window (focusHistoryID 0 in the refreshed IPC
    // data) if it is on the focused workspace. Afterwards trust activeToplevel.
    property bool _focusEventSeen: false
    readonly property var _startupToplevel: {
        const fw = Hyprland.focusedWorkspace;
        return Hyprland.toplevels.values.find(t => t.lastIpcObject?.focusHistoryID === 0 && fw && t.workspace === fw) ?? null;
    }
    readonly property var _toplevel: Hyprland.activeToplevel ?? (_focusEventSeen ? null : _startupToplevel)

    Connections {
        target: Hyprland
        function onActiveToplevelChanged() {
            root._focusEventSeen = true;
        }
    }

    // Fill lastIpcObject (class, window counts) shortly after startup; it is
    // empty until Quickshell has refreshed it.
    Timer {
        interval: 300
        running: true
        onTriggered: {
            Hyprland.refreshMonitors();
            Hyprland.refreshWorkspaces();
            Hyprland.refreshToplevels();
        }
    }

    // Title of the focused window ("" when none).
    readonly property string activeTitle: _toplevel?.title ?? ""
    // App id / class of the focused window, for its icon ("" when none).
    readonly property string activeAppId: _toplevel?.lastIpcObject?.class || (_toplevel?.wayland?.appId ?? "")
    // Icon path for the focused window's app ("" when unknown).
    readonly property string activeIcon: {
        if (activeAppId === "")
            return "";
        // Re-evaluate once the desktop entries have loaded.
        const loaded = DesktopEntries.applications.values.length;
        const e = loaded > 0 ? DesktopEntries.heuristicLookup(activeAppId) : null;
        const name = e?.icon || activeAppId.toLowerCase();
        return Quickshell.iconPath(name, true);
    }
    // Name of Hyprland's focused monitor.
    readonly property string focusedMonitor: Hyprland.focusedMonitor?.name ?? ""

    // Home monitor of workspaces that do not exist yet.
    readonly property string _home: "DP-1"

    function _roleOf(monName: string): string {
        return Screens.roles[monName] ?? monName;
    }

    function _icon(id: int, urgent: bool): string {
        if (urgent)
            return Theme.workspaceIconUrgent;
        return id >= 1 && id <= Theme.workspaceIcons.length ? Theme.workspaceIcons[id - 1] : Theme.workspaceIconOther;
    }

    // Workspace entries for the bar on `monitor` (a real monitor name such as
    // "DP-1"; bar widgets pass their screen's role). Reactive when bound.
    function workspacesOn(monitor: string): var {
        const out = [];
        const seen = {};
        const focusedMon = Hyprland.focusedMonitor;
        for (const ws of Hyprland.workspaces.values) {
            if (ws.id <= 0)
                continue; // special workspaces
            seen[ws.id] = true;
            if (!ws.monitor || _roleOf(ws.monitor.name) !== monitor)
                continue;
            // toplevels updates on window open/close; lastIpcObject.windows did not.
            const n = ws.toplevels.values.length;
            if (ws.id > 5 && n === 0 && !ws.active)
                continue;
            out.push({
                id: ws.id,
                name: ws.name,
                icon: _icon(ws.id, ws.urgent),
                active: ws.active,
                focused: ws.focused,
                urgent: ws.urgent,
                hasWindows: n > 0
            });
        }
        if (monitor === _home) {
            for (let i = 1; i <= 5; i++) {
                if (!seen[i])
                    out.push({
                        id: i,
                        name: String(i),
                        icon: _icon(i, false),
                        active: false,
                        focused: false,
                        urgent: false,
                        hasWindows: false
                    });
            }
        }
        out.sort((a, b) => a.id - b.id);
        return out;
    }

    // Switch to workspace `id`. The config is Lua, so the dispatcher is Lua.
    function activate(id: int): void {
        Hyprland.dispatch(Hyprland.usingLua ? "hl.dsp.focus({workspace=" + id + "})" : "workspace " + id);
    }

    // Dev only: JSON of all public state, for tests (QS_DEBUG=1).
    IpcHandler {
        enabled: Quickshell.env("QS_DEBUG") === "1"
        target: "svc-hypr"

        function state(): string {
            const ws = {};
            const names = ["DP-1", "HDMI-A-1"];
            for (const s of Quickshell.screens)
                names.push(s.name);
            for (const n of names)
                ws[n] = root.workspacesOn(n);
            return JSON.stringify({
                activeTitle: root.activeTitle,
                activeAppId: root.activeAppId,
                activeIcon: root.activeIcon,
                focusedMonitor: root.focusedMonitor,
                workspacesOn: ws
            });
        }
    }
}
