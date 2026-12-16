import QtQuick
import Quickshell
import qs.config
import qs.services

// The control-center button at the right end of the full bar (design: Bar,
// decision 2026-12-15): tune glyph, or the crossed-out bell while
// do-not-disturb is on, with the unread count beside it. Click toggles the
// control center at the top.
BarPill {
    id: root

    // Screen of the bar this widget is in.
    required property ShellScreen screen

    buttons: Qt.LeftButton
    onClicked: Panels.toggle("controlcenter", root.screen, {})

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: Notifs.dnd ? Theme.icons.bellOff : Theme.iconControlCenter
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
