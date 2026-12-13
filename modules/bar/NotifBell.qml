import QtQuick
import Quickshell
import qs.config
import qs.services

// STUB (wave 3). Bell with Notifs.unread; crossed-out bell while
// Notifs.dnd. Click opens the control center at the notifications.
Item {
    id: root

    // Screen of the bar this widget is in.
    required property ShellScreen screen

    implicitWidth: icon.implicitWidth
    implicitHeight: icon.implicitHeight

    Text {
        id: icon
        text: Notifs.dnd ? "\u{F009B}" : "\u{F009A}"
        color: Theme.text
        font.family: Theme.font.icon
        font.pixelSize: Theme.font.iconSize
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: Panels.toggle("controlcenter", root.screen, {
            section: "notifications"
        })
    }
}
