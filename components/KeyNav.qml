import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.services

// Keyboard selection inside a panel (design: Keyboard). The panel lists its
// selectable items in reading order (`collect`), forwards key presses to
// `handle()` and leaves the drawing to the items' own `selected` outline.
//
// An item takes part when it is visible and enabled. It may offer:
//   keyActivate()          Enter / Space (toggle, run, press)
//   keyStep(dir, fine)     ←/→ on a slider: 5 % (Shift: 1 %); return true
//   keyDismiss()           Delete (dismiss a notification)
//   navKey                 any value that survives a rebuild of the list
//                          (e.g. the notification entry), used to find the
//                          item again after a Repeater recreated it
//
// Keys the panel handles itself (letter shortcuts, tray submenu back) go
// before handle(); keys handle() does not use return false and bubble up
// (Esc closes the panel in the host).
//
// ↑/↓ move to the nearest item above/below (grids: same column first), ←/→
// to the nearest item on the same row, Tab / Shift+Tab to the next / previous
// item in list order (wrapping). With nothing selected yet, the first move
// selects the first item (↑ and Shift+Tab: the last).
Item {
    id: nav

    // Returns the selectable items in reading order.
    property var collect: () => []
    // Optional: kept scrolled so the selection stays visible.
    property Flickable flick: null
    // Dev IPC (QS_DEBUG=1): `svc-keys` drives this nav while `live`.
    property bool live: false

    // The selected item, null when none.
    property Item current: null
    // Position of `current` in the last collected list, and its navKey,
    // to find it again when its Repeater rebuilt the rows.
    property int lastIndex: -1
    property var lastKey: undefined

    // Untyped view of an item, for the optional members above.
    function dyn(item: Item): var {
        return item;
    }

    function usable(item: Item): bool {
        return item !== null && item.visible && item.enabled;
    }

    // The members of `list` that can act on a key (have keyActivate or
    // keyStep), e.g. the children of a Column with headings between rows.
    function actionable(list: var): var {
        return Array.from(list).filter(i => i && (typeof i.keyActivate === "function" || typeof i.keyStep === "function"));
    }

    function items(): var {
        return (nav.collect() ?? []).filter(i => nav.usable(i));
    }

    function select(item: Item): void {
        if (nav.current === item) {
            nav.reveal();
            return;
        }
        if (nav.current)
            nav.dyn(nav.current).selected = false;
        nav.current = item;
        if (item) {
            nav.dyn(item).selected = true;
            const list = nav.items();
            nav.lastIndex = list.indexOf(item);
            nav.lastKey = nav.dyn(item).navKey;
            nav.reveal();
        } else {
            nav.lastIndex = -1;
            nav.lastKey = undefined;
        }
    }

    // Run `fn` once the panel content is visible (it is hidden while the
    // surface grows, and hidden items can't be selected).
    property var whenShown: null

    // Run `fn` on the next turn of the event loop, only while this nav
    // exists: the timer dies with the panel content, so nothing queued here
    // runs on a destroyed panel (a queued Qt call-later would).
    property var queued: []
    function later(fn: var): void {
        if (!nav.queued.includes(fn))
            nav.queued = nav.queued.concat([fn]);
        laterTimer.restart();
    }
    Timer {
        id: laterTimer
        interval: Theme.keyNav.defer
        onTriggered: {
            const fns = nav.queued;
            nav.queued = [];
            for (const fn of fns)
                fn();
        }
    }
    function afterShown(fn: var): void {
        if (nav.visible)
            fn();
        else
            nav.whenShown = fn;
    }
    onVisibleChanged: {
        if (nav.visible && nav.whenShown) {
            const fn = nav.whenShown;
            nav.whenShown = null;
            // Later: the rest of the panel turns visible after this item.
            nav.later(fn);
        }
    }

    function selectFirst(): void {
        const list = nav.items();
        nav.select(list.length > 0 ? list[0] : null);
    }

    // The selection was destroyed (its row rebuilt) or hidden: find the same
    // entry again by navKey, else the item now at the same position.
    function restore(): void {
        if (nav.current && nav.usable(nav.current))
            return;
        const index = nav.lastIndex;
        const key = nav.lastKey;
        if (nav.current)
            nav.dyn(nav.current).selected = false;
        nav.current = null;
        if (index < 0)
            return;
        const list = nav.items();
        let found = null;
        if (key !== undefined)
            found = list.find(i => nav.dyn(i).navKey === key) ?? null;
        if (!found && list.length > 0)
            found = list[Math.min(index, list.length - 1)];
        nav.select(found);
    }

    // Centre of an item in scene coordinates.
    function centre(item: Item): point {
        return item.mapToItem(null, item.width / 2, item.height / 2);
    }

    // Nearest item in direction (dx, dy): ±1 on one axis. Vertical moves
    // prefer the closest row, then the closest column; horizontal moves stay
    // on the same row.
    function neighbour(dx: int, dy: int): Item {
        const list = nav.items();
        const from = nav.centre(nav.current);
        let best = null;
        let bestScore = Infinity;
        for (const item of list) {
            if (item === nav.current)
                continue;
            const c = nav.centre(item);
            const ddx = c.x - from.x;
            const ddy = c.y - from.y;
            let score;
            if (dy !== 0) {
                if (ddy * dy <= 0.5)
                    continue;
                score = Math.round(Math.abs(ddy)) * list.length * 10000 + Math.abs(ddx);
            } else {
                const sameRow = Math.abs(ddy) < Math.min(item.height, nav.current.height) / 2;
                if (!sameRow || ddx * dx <= 0.5)
                    continue;
                score = Math.abs(ddx);
            }
            if (score < bestScore) {
                bestScore = score;
                best = item;
            }
        }
        return best;
    }

    function move(dx: int, dy: int): void {
        if (!nav.current || !nav.usable(nav.current)) {
            const list = nav.items();
            if (list.length > 0)
                nav.select(dx < 0 || dy < 0 ? list[list.length - 1] : list[0]);
            return;
        }
        const next = nav.neighbour(dx, dy);
        if (next)
            nav.select(next);
    }

    function tab(delta: int): void {
        const list = nav.items();
        if (list.length === 0)
            return;
        const at = nav.current ? list.indexOf(nav.current) : -1;
        if (at < 0) {
            nav.select(delta > 0 ? list[0] : list[list.length - 1]);
            return;
        }
        nav.select(list[(at + delta + list.length) % list.length]);
    }

    // Keep the selection inside the flickable's view.
    function reveal(): void {
        const f = nav.flick;
        const item = nav.current;
        if (!f || !item)
            return;
        const top = item.mapToItem(f.contentItem, 0, 0).y - Theme.keyNav.revealMargin;
        const bottom = top + item.height + 2 * Theme.keyNav.revealMargin;
        const maxY = Math.max(0, f.contentHeight - f.height);
        // The first and last items scroll all the way, padding included.
        const list = nav.items();
        if (list[0] === item)
            f.contentY = 0;
        else if (list[list.length - 1] === item)
            f.contentY = maxY;
        else if (top < f.contentY)
            f.contentY = Math.max(0, top);
        else if (bottom > f.contentY + f.height)
            f.contentY = Math.min(maxY, bottom - f.height);
    }

    // One key press. Returns true when the key was used (accept the event).
    // Auto-repeat moves and steps sliders, but never activates or dismisses.
    function handle(key: int, modifiers: int, autoRepeat: bool): bool {
        const shift = (modifiers & Qt.ShiftModifier) !== 0;
        const item = nav.current && nav.usable(nav.current) ? nav.dyn(nav.current) : null;
        switch (key) {
        case Qt.Key_Up:
            nav.move(0, -1);
            return true;
        case Qt.Key_Down:
            nav.move(0, 1);
            return true;
        case Qt.Key_Left:
        case Qt.Key_Right:
            {
                const dir = key === Qt.Key_Left ? -1 : 1;
                if (item && typeof item.keyStep === "function" && item.keyStep(dir, shift))
                    return true;
                nav.move(dir, 0);
                return true;
            }
        case Qt.Key_Tab:
            nav.tab(shift ? -1 : 1);
            return true;
        case Qt.Key_Backtab:
            nav.tab(-1);
            return true;
        case Qt.Key_Return:
        case Qt.Key_Enter:
        case Qt.Key_Space:
            if (!autoRepeat && item && typeof item.keyActivate === "function")
                item.keyActivate();
            return true;
        case Qt.Key_Delete:
            if (!autoRepeat && item && typeof item.keyDismiss === "function")
                item.keyDismiss();
            return true;
        }
        return false;
    }

    // The selection was hidden or disabled (e.g. "Clear all" after
    // clearing): move it to a usable item.
    Connections {
        target: nav.current
        function onVisibleChanged(): void {
            nav.later(nav.restore);
        }
        function onEnabledChanged(): void {
            nav.later(nav.restore);
        }
    }

    // A destroyed selection turns `current` into null: look for it again
    // once the rebuilt rows exist.
    onCurrentChanged: {
        if (!nav.current && nav.lastIndex >= 0)
            nav.later(nav.restore);
    }

    // Dev only (QS_DEBUG=1): feed keys to the open panel without real input.
    // `qs ipc call svc-keys key down false`, `key right true` (Shift), `key
    // enter false`; names: up down left right tab backtab enter space delete
    // backspace. `alt true|false` stands in for holding Alt. `state` = JSON.
    IpcHandler {
        target: "svc-keys"
        enabled: nav.live && Panels.debugEnabled

        function key(name: string, shift: bool): string {
            const keys = {
                up: Qt.Key_Up,
                down: Qt.Key_Down,
                left: Qt.Key_Left,
                right: Qt.Key_Right,
                tab: Qt.Key_Tab,
                backtab: Qt.Key_Backtab,
                enter: Qt.Key_Return,
                space: Qt.Key_Space,
                delete: Qt.Key_Delete,
                backspace: Qt.Key_Backspace
            };
            let code = keys[name];
            // Single letters go to the panel's own handler (shortcuts).
            if (code === undefined && name.length === 1)
                code = name.toUpperCase().charCodeAt(0);
            if (code === undefined)
                return "unknown key";
            nav.keyFed(code, shift ? Qt.ShiftModifier : Qt.NoModifier);
            return JSON.stringify(nav.describe());
        }
        function alt(held: bool): void {
            Panels.altHeld = held;
        }
        function state(): string {
            return JSON.stringify(nav.describe());
        }
    }

    // Emitted by the dev IPC; the panel routes it like a real key press
    // (letter shortcuts first, then handle()).
    signal keyFed(int key, int modifiers)

    function describe(): var {
        const list = nav.items();
        const c = nav.dyn(nav.current);
        return {
            index: c ? list.indexOf(c) : -1,
            count: list.length,
            item: c ? String([c.label, c.title, c.tooltip, c.text, c.icon].find(t => typeof t === "string" && t !== "") ?? c) : null,
            altHeld: Panels.altHeld
        };
    }
}
