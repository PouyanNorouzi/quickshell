pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.SystemTray
import qs.config

// Which panel is open, on which screen, and how it was opened. Only one
// panel is open at a time; opening one closes the other. Holds the
// IpcHandlers for the global keybinds (`qs ipc call <target> <fn>`).
//
// Panel names: "controlcenter", "calendar", "launcher" (panels) and
// "mixer", "media", "tray" (popouts under a bar module). The power actions,
// Bluetooth and network are pages of the control center (sections "power",
// "bluetooth", "network").
//
// UI reads the properties; only call the functions to change them.
Singleton {
    id: root

    // Name of the open panel, "" when none.
    property string current: ""
    // Screen the panel is open on (null when none was opened yet).
    property ShellScreen screen: null
    // Popouts: x-centre of the bar module that opened it, in screen px.
    property real anchorX: 0
    // Opened from a keybind (IPC): the panel takes keyboard focus.
    property bool byKeyboard: false
    // Where the control center should open: "" (the top), "notifications"
    // (scrolled to the list), "bluetooth", "network" or "power" (on that
    // page). While
    // it is open, the control center keeps this naming its shown page.
    property string section: ""
    // Extra data for the open panel, e.g. the SystemTrayItem whose menu the
    // "tray" popout shows.
    property var payload: null
    readonly property bool anyOpen: current !== ""
    // Alt is held while a panel has keyboard focus: show Keycap hints. Set by
    // the host (the overlay sees the key events), reset when the panel closes.
    property bool altHeld: false
    onCurrentChanged: altHeld = false

    // Dev only, off unless the env var QS_DEBUG=1: the `debug` IPC target and
    // the debug surfaces exist only then.
    readonly property bool debugEnabled: Quickshell.env("QS_DEBUG") === "1"
    // Dev only: debug surfaces on the frame edges ("top", "corner", "right",
    // "bottom", "left") and demo mode (toasts + OSD stubs shown).
    property var debugEdges: []
    property bool demo: false

    function isOpen(name: string, screen: ShellScreen): bool {
        return current === name && root.screen === screen;
    }

    // opts: { keyboard: bool, x: real (popout anchor), section: string, payload: var }
    function open(name: string, screen: ShellScreen, opts): void {
        const o = opts ?? {};
        const payload = o.payload ?? null;
        // Not under a fullscreen window: the panel would be hidden but
        // still take the keyboard (and focus is not given back on close).
        if (!screen || Screens.hasFullscreen(screen))
            return;
        if (isOpen(name, screen) && root.payload === payload) {
            section = o.section ?? "";
            byKeyboard = byKeyboard || (o.keyboard ?? false);
            return;
        }
        // Close first so a closing popout keeps its old anchor and screen.
        current = "";
        root.screen = screen;
        anchorX = o.x ?? 0;
        byKeyboard = o.keyboard ?? false;
        section = o.section ?? "";
        root.payload = payload;
        current = name;
    }

    function close(): void {
        current = "";
    }

    // Forget where the control center was asked to open (e.g. after the
    // Bluetooth page was left), so asking again changes `section`.
    function clearSection(): void {
        section = "";
    }
    // The control center shows the page `name` ("bluetooth", "network",
    // "power"), opened from inside it (a tile's `›`, Shift+letter).
    function setSection(name: string): void {
        section = name;
    }

    // Closes the panel if it is open on `screen` (same payload), else opens it.
    function toggle(name: string, screen: ShellScreen, opts): void {
        const o = opts ?? {};
        if (isOpen(name, screen) && root.payload === (o.payload ?? null))
            close();
        else
            open(name, screen, o);
    }

    // From a bar module click (mouse): closes `name` if it is open on
    // `screen` showing `section`, else opens it there with that section (an
    // open control center swaps to that page).
    function toggleSection(name: string, screen: ShellScreen, section: string): void {
        if (isOpen(name, screen) && root.section === section)
            close();
        else
            open(name, screen, {
                section: section
            });
    }

    // From a bar module click: popout centred under `item` on `screen`.
    function togglePopout(name: string, screen: ShellScreen, item: Item, payload): void {
        const p = item.mapToItem(null, item.width / 2, 0);
        toggle(name, screen, {
            x: p.x,
            payload: payload ?? null
        });
    }

    // From a keybind: on the screen with Hyprland's focused monitor.
    function toggleFromKeyboard(name: string, section: string): void {
        toggle(name, Screens.focused, {
            keyboard: true,
            section: section
        });
    }

    function openFromKeyboard(name: string, section: string): void {
        open(name, Screens.focused, {
            keyboard: true,
            section: section
        });
    }

    // Close if the panel's screen gets a fullscreen window.
    readonly property bool coveredByFullscreen: current !== "" && Screens.hasFullscreen(screen)
    onCoveredByFullscreenChanged: if (coveredByFullscreen)
        close()

    // Close if the screen the panel is on goes away.
    Connections {
        target: Quickshell

        function onScreensChanged(): void {
            if (root.current !== "" && !Screens.list.includes(root.screen))
                root.close();
        }
    }

    IpcHandler {
        target: "launcher"

        function toggle(): void {
            root.toggleFromKeyboard("launcher", "");
        }
        function open(): void {
            root.openFromKeyboard("launcher", "");
        }
        function close(): void {
            if (root.current === "launcher")
                root.close();
        }
    }

    IpcHandler {
        target: "controlcenter"

        function toggle(): void {
            root.toggleFromKeyboard("controlcenter", "");
        }
        function open(): void {
            root.openFromKeyboard("controlcenter", "");
        }
        // Opens the control center on its Bluetooth page.
        function bluetooth(): void {
            root.openFromKeyboard("controlcenter", "bluetooth");
        }
        // Opens the control center on its Network page.
        function network(): void {
            root.openFromKeyboard("controlcenter", "network");
        }
        function close(): void {
            if (root.current === "controlcenter")
                root.close();
        }
    }

    // The control center, scrolled to the notifications.
    IpcHandler {
        target: "notifications"

        // Closes only if already showing the notifications; otherwise opens
        // the control center there (or scrolls an open one there).
        function toggle(): void {
            if (root.isOpen("controlcenter", Screens.focused) && root.section === "notifications")
                root.close();
            else
                root.openFromKeyboard("controlcenter", "notifications");
        }
        function open(): void {
            root.openFromKeyboard("controlcenter", "notifications");
        }
        function close(): void {
            if (root.current === "controlcenter")
                root.close();
        }
    }

    IpcHandler {
        target: "calendar"

        function toggle(): void {
            root.toggleFromKeyboard("calendar", "");
        }
        function open(): void {
            root.openFromKeyboard("calendar", "");
        }
        function close(): void {
            if (root.current === "calendar")
                root.close();
        }
    }

    // The control center's power page (Super+Esc; the target name stays, so
    // the Hyprland bind is unchanged).
    IpcHandler {
        target: "power"

        // Closes only if the control center already shows the power page on
        // the focused screen; otherwise opens it there (or swaps an open
        // control center to the page).
        function toggle(): void {
            if (root.isOpen("controlcenter", Screens.focused) && root.section === "power")
                root.close();
            else
                root.openFromKeyboard("controlcenter", "power");
        }
        function open(): void {
            root.openFromKeyboard("controlcenter", "power");
        }
        // Closes only while the control center shows the power page.
        function close(): void {
            if (root.current === "controlcenter" && root.section === "power")
                root.close();
        }
    }

    IpcHandler {
        target: "brightness"

        // Step the focused monitor (Brightness clamps, coalesces, and emits
        // adjusted, which shows the OSD).
        function up(): void {
            Brightness.step(Screens.roleOf(Screens.focused), Theme.bar.brightnessStep);
        }
        function down(): void {
            Brightness.step(Screens.roleOf(Screens.focused), -Theme.bar.brightnessStep);
        }
    }

    IpcHandler {
        target: "dnd"

        function toggle(): void {
            Notifs.toggleDnd();
        }
        function enable(): void {
            Notifs.setDnd(true);
        }
        function disable(): void {
            Notifs.setDnd(false);
        }
    }

    // Items of a Quickshell object model (untyped for qmllint); used by the debug IPC only.
    function valuesOf(model: var): var {
        return model.values;
    }

    // Dev only (QS_DEBUG=1). `qs ipc call debug edges top,corner` shows test surfaces;
    // `debug edges all`, `debug edges none`; `debug demo true` shows the
    // toast and OSD stubs; `debug click mixer 1800` opens a popout as if
    // clicked at x=1800 on the first shell screen; `debug clickSection
    // controlcenter network` clicks like the network icon; `debug state`
    // prints state.
    IpcHandler {
        target: "debug"
        enabled: root.debugEnabled

        function edges(list: string): void {
            if (list === "all")
                root.debugEdges = ["top", "corner", "right", "bottom", "left"];
            else if (list === "none" || list === "")
                root.debugEdges = [];
            else
                root.debugEdges = list.split(",");
        }
        function demo(on: bool): void {
            root.demo = on;
        }
        // For "tray", x also stands in for the tray item (payload), so two
        // clicks at different x switch items like real tray icons do.
        function click(name: string, x: real): void {
            root.toggle(name, Screens.list[0] ?? null, {
                x: x,
                payload: name === "tray" ? x : null
            });
        }
        // Like a bar module's click that opens a control center page (the
        // network icon: `clickSection controlcenter network`), on the first
        // shell screen.
        function clickSection(name: string, section: string): void {
            root.toggleSection(name, Screens.list[0] ?? null, section);
        }
        // Opens the menu of the n-th tray item like a right-click would,
        // centred at x=2200.
        function tray(index: int): void {
            const items = root.valuesOf(SystemTray.items);
            if (index < 0 || index >= items.length)
                return;
            root.toggle("tray", Screens.list[0] ?? null, {
                x: 2200,
                payload: items[index]
            });
        }
        function state(): string {
            return JSON.stringify({
                current: root.current,
                screen: root.screen ? root.screen.name : null,
                fullscreen: Screens.hasFullscreen(Screens.focused),
                anchorX: root.anchorX,
                byKeyboard: root.byKeyboard,
                altHeld: root.altHeld,
                section: root.section,
                debugEdges: root.debugEdges,
                demo: root.demo
            });
        }
    }
}
