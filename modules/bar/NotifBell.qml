import QtQuick
import Quickshell
import qs.config
import qs.services

// Bell (crossed out while do-not-disturb) with the unread count beside it.
// Click opens the control center at the notifications.
BarPill {
    id: root

    // Screen of the bar this widget is in.
    required property ShellScreen screen

    buttons: Qt.LeftButton
    onClicked: Panels.toggle("controlcenter", root.screen, {
        section: "notifications"
    })

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: Notifs.dnd ? Theme.icons.bellOff : Theme.icons.bell
        color: Theme.text
        font.family: Theme.font.icon
        font.pixelSize: Theme.font.iconSize
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        visible: Notifs.unread > 0
        text: Notifs.unread
        color: Theme.text
        font.family: Theme.font.mono
        font.pixelSize: Theme.font.secondary
    }
}
