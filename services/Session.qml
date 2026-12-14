pragma Singleton

import QtQuick
import Quickshell

// STUB (filled in with the power menu). Runs the power menu's actions; the
// UI never runs commands itself. Commands from design.md, Power menu.
Singleton {
    id: root

    // The power menu's items in order. `confirm`: needs a second Enter.
    readonly property var actions: [
        {
            id: "lock",
            label: "Lock",
            command: ["hyprlock"],
            confirm: false
        },
        {
            id: "logout",
            label: "Log out",
            command: ["hyprshutdown", "--no-exit", "-t", "Logging out..."],
            confirm: false
        },
        {
            id: "suspend",
            label: "Suspend",
            command: ["systemctl", "suspend"],
            confirm: false
        },
        {
            id: "reboot",
            label: "Reboot",
            command: ["hyprshutdown", "-t", "Restarting...", "--post-cmd", "systemctl reboot"],
            confirm: true
        },
        {
            id: "shutdown",
            label: "Shut down",
            command: ["hyprshutdown", "--post-cmd", "systemctl poweroff"],
            confirm: true
        }
    ]

    // Run the action with this id, detached from the shell. Unknown ids do
    // nothing. Dev: QS_SESSION_DRYRUN=1 only logs the exact argv, so tests
    // can trigger rows without ending the session.
    function run(id: string): void {
        const action = root.actions.find(a => a.id === id);
        if (!action)
            return;
        if (Quickshell.env("QS_SESSION_DRYRUN") === "1") {
            console.log("Session dry run (" + action.id + "): " + JSON.stringify(action.command));
            return;
        }
        Quickshell.execDetached(action.command);
    }
}
