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
// Which workspaces belong to which monitor (matches Waybar today, with
// "all-outputs": false and no persistent workspaces): each monitor lists
// exactly the workspaces Hyprland has on it (they have windows or are
// active), sorted by id. Special workspaces (negative id, or a name starting
// "special:") are left out. A workspace that moves monitors moves with it.
// Headless test monitors are mapped to their role with QS_SCREEN_ROLES, via
// Screens.roles.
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

    // Last window that had focus, per workspace id (updated on focus events).
    property var _lastOn: ({})

    Connections {
        target: Hyprland
        function onActiveToplevelChanged() {
            root._focusEventSeen = true;
            const t = Hyprland.activeToplevel;
            const id = t?.workspace?.id;
            if (t && id !== undefined) {
                const next = Object.assign({}, root._lastOn);
                next[id] = t;
                root._lastOn = next;
            }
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
    readonly property string activeIcon: _iconFor(activeAppId)

    function _iconFor(appId: string): string {
        if (appId === "")
            return "";
        // Re-evaluate once the desktop entries have loaded.
        const loaded = DesktopEntries.applications.values.length;
        const e = loaded > 0 ? DesktopEntries.heuristicLookup(appId) : null;
        const name = e?.icon || appId.toLowerCase();
        return Quickshell.iconPath(name, true);
    }
    // The window shown for `monitor` (a role such as "DP-1"): the last
    // focused window on that monitor's active workspace (the global active
    // window if it is there, else the remembered one), else the most
    // recently focused one there; null on an empty workspace. Like Waybar's
    // separate-outputs.
    function _toplevelOn(monitor: string): var {
        let ws = null;
        for (const m of Hyprland.monitors.values) {
            if (_roleOf(m.name) === monitor) {
                ws = m.activeWorkspace;
                break;
            }
        }
        if (!ws)
            return null;
        const list = ws.toplevels.values;
        if (list.length === 0)
            return null;
        if (_toplevel && _toplevel.workspace === ws)
            return _toplevel;
        const last = _lastOn[ws.id];
        if (last && list.indexOf(last) >= 0)
            return last;
        let best = list[0];
        for (const t of list) {
            const h = t.lastIpcObject?.focusHistoryID ?? 1000;
            if (h < (best.lastIpcObject?.focusHistoryID ?? 1000))
                best = t;
        }
        return best;
    }

    // Title of the window on `monitor` ("" when none). Reactive when bound.
    function activeTitleOn(monitor: string): string {
        return _toplevelOn(monitor)?.title ?? "";
    }

    // App id / class of the window on `monitor` ("" when none).
    function activeAppIdOn(monitor: string): string {
        const t = _toplevelOn(monitor);
        return t?.lastIpcObject?.class || (t?.wayland?.appId ?? "");
    }

    // Icon path for the app of the window on `monitor` ("" when unknown).
    function activeIconOn(monitor: string): string {
        return _iconFor(activeAppIdOn(monitor));
    }

    // Name of Hyprland's focused monitor.
    readonly property string focusedMonitor: Hyprland.focusedMonitor?.name ?? ""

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
        for (const ws of Hyprland.workspaces.values) {
            if (ws.id < 0 || ws.name.startsWith("special:"))
                continue;
            if (!ws.monitor || _roleOf(ws.monitor.name) !== monitor)
                continue;
            // toplevels updates on window open/close; lastIpcObject.windows did not.
            const n = ws.toplevels.values.length;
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
                titleOn: {
                    "DP-1": root.activeTitleOn("DP-1"),
                    "HDMI-A-1": root.activeTitleOn("HDMI-A-1")
                },
                iconOn: {
                    "DP-1": root.activeIconOn("DP-1"),
                    "HDMI-A-1": root.activeIconOn("HDMI-A-1")
                },
                workspacesOn: ws
            });
        }
    }
}
