pragma Singleton

import QtQuick
import Quickshell

// STUB (wave 2 fills it in). Keep awake = idle inhibitor. The host owns the
// Quickshell.Wayland IdleInhibitor (it needs a window): every overlay has
// one bound to `active`, so this service only holds the state.
Singleton {
    id: root

    // Idle is inhibited.
    property bool active: false

    function setActive(value: bool): void {
        active = value;
    }
    function toggle(): void {
        active = !active;
    }
}
