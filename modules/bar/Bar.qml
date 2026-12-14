import QtQuick
import Quickshell
import qs.config

// The full bar (DP-1 and any unknown screen): left = workspaces and window
// title, centre = clock and focus status, right = status icons. The host
// sizes it to the bar strip. Widgets only read services and call Panels.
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
        WindowTitle {
            screen: root.screen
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

        Privacy {
            screen: root.screen
        }
        MediaTitle {
            screen: root.screen
        }
        Volume {
            screen: root.screen
        }
        BrightnessIcon {
            screen: root.screen
            monitor: root.role
        }
        NetworkIcon {
            screen: root.screen
        }
        Tray {
            screen: root.screen
        }
        NotifBell {
            screen: root.screen
        }
        PowerButton {
            screen: root.screen
        }
    }
}
