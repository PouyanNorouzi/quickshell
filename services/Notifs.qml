pragma Singleton

import QtQuick
import Quickshell

// STUB (wave 2 fills it in). The notification server (replaces dunst):
// history, toasts, do-not-disturb. Wave 2 adds a NotificationServer
// (Quickshell.Services.Notifications) with keepOnReload; the history stays in
// memory only.
//
// Entry objects (in `history` and `toasts`) are QtObjects with:
//   notification  the Quickshell Notification (id, appName, appIcon, summary,
//                 body, urgency, actions, image, hints)
//   time          Date it arrived
//   read          bool, false until the control center has shown it
// Wave 2 may add fields; these three stay.
Singleton {
    id: root

    // All notifications of this session, newest first.
    readonly property var history: []
    // Entries to show as toasts now (max Theme.size.maxToasts), oldest first,
    // so the newest is at the bottom next to the frame. Empty while DND is on,
    // except critical ones. Notifs owns the timeouts: low/normal leave after
    // Theme.anim.toastTimeout ms (paused while hovered), critical stay until
    // dismissed.
    readonly property var toasts: []
    // Entries in history not yet seen in the control center.
    readonly property int unread: 0
    // Do not disturb: no toasts (critical still show), history still fills.
    readonly property bool dnd: false

    // Emitted when a new entry arrives (after it is added to history/toasts).
    signal received(var entry)

    function toggleDnd(): void {
    }

    function setDnd(value: bool): void {
    }

    // Remove one entry from history (and its toast), closing the notification.
    function dismiss(entry): void {
    }

    // Remove every entry from history.
    function clear(): void {
    }

    // Run an action of the entry by its identifier ("default" for a click on
    // the entry itself), then dismiss it unless it is resident.
    function invoke(entry, identifier: string): void {
    }

    // Hide the toast but keep the entry in history (toast timeout or swipe).
    function expireToast(entry): void {
    }

    // The pointer is over this toast (true) or left it (false): pauses and
    // resumes its timeout. Called by the Toasts module.
    function setToastHovered(entry, hovered: bool): void {
    }

    // Mark everything read (the control center calls this when it shows the list).
    function markAllRead(): void {
    }
}
