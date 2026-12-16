pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import qs.config

// The notification server (replaces dunst): history, toasts, do-not-disturb.
// A NotificationServer with keepOnReload; the history stays in memory only.
//
// Entry objects (in `history` and `toasts`) are QtObjects with:
//   notification  the Quickshell Notification (id, appName, appIcon, summary,
//                 body, urgency, actions, image, hints). Stays readable after
//                 the notification closed (JS-owned), so a toast that slides
//                 out can still read it.
//   time          Date it arrived (a replacement counts as a new arrival)
//   read          bool, false until the control center has shown it
//   notifId       the notification's D-Bus id (number)
//   hovered       bool, the pointer is over its toast (setToastHovered)
//   closed        bool, true once the entry left the history (dismissed,
//                 closed by the sender, cleared); such an entry is dead
//
// Toast timeout rule (one rule, the sender's `expireTimeout` is ignored):
// low and normal urgency toasts leave after Theme.anim.toastTimeout ms, no
// matter what the sender asked for; critical toasts stay until dismissed.
// Leaving a toast only hides it, the entry stays in the history and the
// notification stays open (so the sender sees no close signal).
//
// A replacement (`notify-send -r ID`, replaces_id) updates the same entry in
// place (the server only changes the Notification's properties): it moves to
// the top of the history, becomes unread, and shows its toast again with a
// fresh timeout. Every replacement counts, even one with identical content
// (the server re-emits the property signals; checked on a private bus).
// A sender closing a notification removes the entry.
//
// Reload: the server keeps tracked notifications and announces them again;
// the history is rebuilt from them (no toasts). `dnd` and each entry's time
// and read flag are saved in PersistentProperties (memory only, nothing on
// disk).
Singleton {
    id: root

    // All notifications of this session, newest first. Replaced, never
    // mutated in place.
    readonly property var history: _history
    // Entries to show as toasts now (max Theme.size.maxToasts), oldest first,
    // so the newest is at the bottom next to the frame. Empty while DND is on,
    // except critical ones. Notifs owns the timeouts: low/normal leave after
    // Theme.anim.toastTimeout ms (paused while hovered), critical stay until
    // dismissed. Replaced, never mutated in place.
    readonly property var toasts: _toasts
    // Entries in history not yet seen in the control center.
    readonly property int unread: _unread
    // Do not disturb: no toasts (critical still show), history still fills.
    readonly property bool dnd: persist.dnd

    // Emitted when a new entry arrives (after it is added to history/toasts).
    // Also emitted for a replacement (the same entry again).
    signal received(var entry)

    // Untyped alias of the server's model (qmllint does not know `values`).
    readonly property var trackedModel: server.trackedNotifications
    property var _history: []
    property var _toasts: []
    property int _unread: 0

    function toggleDnd(): void {
        setDnd(!persist.dnd);
    }

    function setDnd(value: bool): void {
        if (persist.dnd === value)
            return;
        persist.dnd = value;
        if (value) {
            // Hide the toasts DND silences; critical ones stay.
            for (const e of _toasts.slice()) {
                if (!_isCritical(e))
                    expireToast(e);
            }
        }
    }

    // Remove one entry from history (and its toast), closing the notification.
    function dismiss(entry): void {
        if (!entry)
            return;
        const n = entry.notification;
        _remove(entry);
        if (n && n.tracked)
            n.dismiss();
    }

    // Remove every entry from history.
    function clear(): void {
        for (const e of _history.slice())
            dismiss(e);
    }

    // Run an action of the entry by its identifier ("default" for a click on
    // the entry itself: the action with identifier "default" if the sender
    // gave one, otherwise it only dismisses), then dismiss it unless it is
    // resident (a resident one only loses its toast).
    function invoke(entry, identifier: string): void {
        if (!entry || entry.closed)
            return;
        const n = entry.notification;
        if (n) {
            for (const a of n.actions) {
                if (a.identifier === identifier) {
                    a.invoke();
                    break;
                }
            }
        }
        if (n && n.resident)
            expireToast(entry);
        else
            dismiss(entry);
    }

    // Hide the toast but keep the entry in history (toast timeout or swipe).
    function expireToast(entry): void {
        if (!entry)
            return;
        entry.timer.stop();
        entry.hovered = false;
        if (_toasts.indexOf(entry) >= 0)
            _toasts = _toasts.filter(e => e !== entry);
    }

    // The pointer is over this toast (true) or left it (false): pauses and
    // resumes its timeout (the remaining time continues, it does not restart).
    // Called by the Toasts module.
    function setToastHovered(entry, hovered: bool): void {
        if (!entry || entry.hovered === hovered)
            return;
        entry.hovered = hovered;
        if (_toasts.indexOf(entry) < 0 || _isCritical(entry))
            return;
        if (hovered) {
            if (entry.timer.running) {
                entry.remaining = Math.max(1, entry.remaining - (Date.now() - entry.startedAt));
                entry.timer.stop();
            }
        } else {
            _runTimer(entry);
        }
    }

    // Mark everything read (the control center calls this when it shows the list).
    function markAllRead(): void {
        for (const e of _history)
            e.read = true;
        _changed();
    }

    // The entry's body made safe for a Text with textFormat StyledText: only
    // plain <b>, <i> and <u> (no attributes) are kept, balanced; every other
    // tag (images, links, anything else) is dropped and its text kept, and
    // entities are decoded and escaped again, so unsafe markup shows as plain
    // text. Line breaks (newline or <br>) become <br>. Works on an entry or
    // on a Notification.
    function bodyText(entry): string {
        const n = entry && entry.notification !== undefined ? entry.notification : entry;
        const raw = n && n.body ? String(n.body) : "";
        if (raw === "")
            return "";
        const named = {
            amp: "&",
            lt: "<",
            gt: ">",
            quot: "\"",
            apos: "'",
            nbsp: " "
        };
        const decode = t => t.replace(/&(#x[0-9a-fA-F]+|#[0-9]+|[a-zA-Z]+);/g, (m, e) => {
                if (e[0] === "#") {
                    const code = e[1] === "x" ? parseInt(e.slice(2), 16) : parseInt(e.slice(1), 10);
                    return code > 0 && code <= 0x10FFFF ? String.fromCodePoint(code) : "";
                }
                return Object.prototype.hasOwnProperty.call(named, e) ? named[e] : m;
            });
        const escape = t => t.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
        let out = "";
        const open = [];
        // A tag is "<" or "</" + a name, then nothing, or space/slash and
        // anything but angle brackets, then ">". Attributes are dropped.
        const tagPattern = /^<(\/?)([a-zA-Z][a-zA-Z0-9]*)(?:[\s\/][^<>]*)?>$/;
        for (const part of raw.split(/(<\/?[a-zA-Z][^<>]*>)/)) {
            const tag = tagPattern.exec(part);
            if (tag) {
                const name = tag[2].toLowerCase();
                const closing = tag[1] === "/";
                const selfClosing = part.endsWith("/>");
                if (name === "br") {
                    if (!closing)
                        out += "<br>";
                } else if (name === "b" || name === "i" || name === "u") {
                    if (!closing && !selfClosing) {
                        open.push(name);
                        out += "<" + name + ">";
                    } else if (closing && open.length > 0 && open[open.length - 1] === name) {
                        open.pop();
                        out += "</" + name + ">";
                    }
                }
                continue;
            }
            out += escape(decode(part)).replace(/\r?\n/g, "<br>");
        }
        while (open.length > 0)
            out += "</" + open.pop() + ">";
        return out;
    }

    // ---- internals ----

    // Dev-only: plain-data view of an entry for the svc-notifs IPC.
    function _info(e) {
        const n = e.notification;
        return {
            id: e.notifId,
            appName: n ? n.appName : null,
            summary: n ? n.summary : null,
            body: n ? n.body : null,
            urgency: n ? NotificationUrgency.toString(n.urgency) : null,
            appIcon: n ? n.appIcon : null,
            image: n ? n.image : null,
            hints: n ? n.hints : null,
            actions: n ? n.actions.map(a => a.identifier + "=" + a.text) : [],
            resident: n ? n.resident : null,
            expireTimeout: n ? n.expireTimeout : null,
            read: e.read,
            hovered: e.hovered,
            timerRunning: e.timer.running,
            remaining: e.remaining,
            age: Date.now() - e.time.getTime()
        };
    }

    function _isCritical(entry): bool {
        return !!entry.notification && entry.notification.urgency === NotificationUrgency.Critical;
    }

    // Start (or restart) the countdown with the entry's remaining time.
    function _runTimer(entry): void {
        entry.startedAt = Date.now();
        entry.timer.interval = entry.remaining;
        entry.timer.restart();
    }

    // Recount unread and save what survives a reload.
    function _changed(): void {
        _unread = _history.filter(e => !e.read).length;
        persist.saved = JSON.stringify(_history.map(e => ({
                    id: e.notifId,
                    time: e.time.getTime(),
                    read: e.read
                })));
    }

    // Show the entry as a toast (DND permitting); newest last, the oldest is
    // pushed out into history only when there are too many.
    function _showToast(entry): void {
        if (persist.dnd && !_isCritical(entry))
            return;
        entry.remaining = Theme.anim.toastTimeout;
        let list = _toasts.filter(e => e !== entry);
        list.push(entry);
        while (list.length > Theme.size.maxToasts) {
            expireToast(list[0]);
            list = list.slice(1);
        }
        _toasts = list;
        if (!_isCritical(entry) && !entry.hovered)
            _runTimer(entry);
        else
            entry.timer.stop();
    }

    // Take an entry out of history and toasts and stop its timer.
    function _remove(entry): void {
        if (entry.closed)
            return;
        entry.closed = true;
        entry.timer.stop();
        entry.hovered = false;
        _toasts = _toasts.filter(e => e !== entry);
        _history = _history.filter(e => e !== entry);
        _changed();
    }

    function _find(id) {
        return _history.find(e => e.notifId === id) ?? null;
    }

    function _makeEntry(n, time: date, read: bool) {
        return entryComp.createObject(null, {
            owner: root,
            notification: n,
            notifId: n.id,
            time: time,
            read: read
        });
    }

    // A new notification arrived from the server.
    function _arrived(n): void {
        n.tracked = true;
        const old = _saved[n.id];
        if (old) {
            // Kept across a reload: back into the history, in id order.
            const r = _makeEntry(n, new Date(old.time), old.read);
            _history = _history.concat([r]).sort((a, b) => b.notifId - a.notifId);
            _changed();
            return;
        }
        const e = _makeEntry(n, new Date(), false);
        _history = [e].concat(_history);
        // Cap the history: the oldest entries are dismissed (notification
        // closed, entry removed, saved state updated).
        while (_history.length > Theme.maxHistory)
            dismiss(_history[_history.length - 1]);
        _changed();
        _showToast(e);
        _playSound(e);
        received(e);
    }

    // Play the notification sound for a truly new arrival (never for a
    // replacement or a rebuilt history). Silent under DND (critical excepted),
    // with the `suppress-sound` hint, within Theme.sound.minGap ms of the
    // last one, or while the player still runs. A missing file or player just
    // fails quietly.
    function _playSound(entry): void {
        if (persist.dnd && !_isCritical(entry))
            return;
        const h = entry.notification ? entry.notification.hints : null;
        const s = h ? h["suppress-sound"] : undefined;
        if (s === true || (typeof s === "number" && s !== 0))
            return;
        const now = Date.now();
        if (player.running || now - _lastSound < Theme.sound.minGap)
            return;
        _lastSound = now;
        player.running = true;
    }

    property real _lastSound: 0

    Process {
        id: player
        command: ["pw-play", Theme.sound.file]
    }

    // The server updated an existing notification in place (a replacement:
    // `notify-send -r`, replaces_id; it emits no `notification` signal, only
    // the changed property signals). Several signals per update are coalesced
    // into one call. The same entry becomes a fresh arrival: top of the
    // history, unread, toast shown again with a full timeout.
    function _updated(entry): void {
        if (entry.closed || entry.updatePending)
            return;
        entry.updatePending = true;
        Qt.callLater(() => {
            entry.updatePending = false;
            if (entry.closed)
                return;
            entry.time = new Date();
            entry.read = false;
            _history = [entry].concat(_history.filter(x => x !== entry));
            _changed();
            _showToast(entry);
            received(entry);
        });
    }

    // The notifications the server tracks.
    function _tracked() {
        return trackedModel.values;
    }

    // Time and read flag saved before a reload, by notification id. After a
    // reload the new server announces every kept notification again through
    // `notification`; those are restored quietly (no toast, no `received`).
    property var _saved: ({})

    // The saved values arrived (reload only): remember them and apply them to
    // entries that were already announced.
    function _restore(): void {
        const list = JSON.parse(persist.saved);
        const map = {};
        for (const x of list)
            map[x.id] = x;
        _saved = map;
        for (const e of _history) {
            const x = map[e.notifId];
            if (x) {
                e.time = new Date(x.time);
                e.read = x.read;
            }
        }
        _changed();
    }

    PersistentProperties {
        id: persist
        reloadableId: "notifs"

        // Saved values only arrive here, after the component is complete.
        onReloaded: root._restore()

        property bool dnd: false
        // JSON text: a JS array cannot be handed to the next engine.
        property string saved: "[]"
    }

    NotificationServer {
        id: server
        keepOnReload: true
        persistenceSupported: true
        actionsSupported: true
        actionIconsSupported: false
        imageSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: false
        bodyImagesSupported: false
        inlineReplySupported: false
        // The `value` hint shows as a progress bar; `suppress-sound` mutes the sound.
        extraHints: ["value", "suppress-sound"]

        onNotification: n => root._arrived(n)
    }

    Component {
        id: entryComp

        QtObject {
            id: self

            property var owner: null
            property var notification: null
            property int notifId: 0
            property date time: new Date()
            property bool read: false
            property bool hovered: false
            property bool closed: false
            // An update is queued (see Notifs._updated).
            property bool updatePending: false
            // Toast countdown bookkeeping (ms left, and when it last started).
            property real remaining: 0
            property real startedAt: 0

            // Only runs while the entry is a visible, unpaused non-critical toast.
            property Timer timer: Timer {
                onTriggered: self.owner.expireToast(self)
            }

            // The sender (or we) closed the notification: the entry is gone.
            property Connections watcher: Connections {
                target: self.notification
                ignoreUnknownSignals: true

                function onClosed(reason) {
                    self.owner._remove(self);
                }

                // A replacement changes the notification in place.
                function onSummaryChanged() {
                    self.owner._updated(self);
                }
                function onBodyChanged() {
                    self.owner._updated(self);
                }
                function onUrgencyChanged() {
                    self.owner._updated(self);
                }
                function onActionsChanged() {
                    self.owner._updated(self);
                }
                function onImageChanged() {
                    self.owner._updated(self);
                }
                function onAppIconChanged() {
                    self.owner._updated(self);
                }
                function onHintsChanged() {
                    self.owner._updated(self);
                }
            }
        }
    }

    // Dev-only: JSON of the public state and small helpers, for tests
    // (QS_DEBUG=1).
    IpcHandler {
        enabled: Quickshell.env("QS_DEBUG") === "1"
        target: "svc-notifs"

        function state(): string {
            return JSON.stringify({
                dnd: root.dnd,
                unread: root.unread,
                tracked: root._tracked().length,
                history: root.history.map(root._info),
                toasts: root.toasts.map(root._info)
            });
        }

        function hover(id: int, hovered: bool): void {
            root.setToastHovered(root._find(id), hovered);
        }

        function invoke(id: int, action: string): void {
            root.invoke(root._find(id), action);
        }

        function dismiss(id: int): void {
            root.dismiss(root._find(id));
        }

        function expire(id: int): void {
            root.expireToast(root._find(id));
        }

        function clear(): void {
            root.clear();
        }

        function markRead(): void {
            root.markAllRead();
        }
    }
}
