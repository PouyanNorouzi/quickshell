import QtQuick
import Quickshell
import qs.config

// The compact bar (HDMI-A-1): workspaces, clock with focus status, and DDC
// brightness for this monitor.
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

    Row {
        anchors.right: parent.right
        anchors.rightMargin: Theme.size.frame + Theme.size.padding
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.size.padding

        BrightnessIcon {
            screen: root.screen
            monitor: root.role
        }
    }
}
