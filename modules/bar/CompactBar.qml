import QtQuick
import Quickshell
import qs.config

// The compact bar (HDMI-A-1): workspaces and the clock with focus status.
// No right group: Super+A opens the control center here (decision
// 2026-12-15).
Item {
    id: root

    required property ShellScreen screen
    // Real monitor name this screen acts as ("DP-1", "HDMI-A-1", ...).
    required property string role

    Row {
        anchors.left: parent.left
        anchors.leftMargin: Theme.size.frame + Theme.size.padding
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.size.padding

        Workspaces {
            screen: root.screen
            monitor: root.role
        }
    }

    Row {
        anchors.centerIn: parent
        spacing: Theme.size.padding

        Clock {
            screen: root.screen
        }
        FocusStatus {
            screen: root.screen
        }
    }
}
