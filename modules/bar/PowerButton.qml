import QtQuick
import Quickshell
import qs.config
import qs.services

// Power icon; click toggles the power menu.
BarPill {
    id: root

    // Screen of the bar this widget is in.
    required property ShellScreen screen

    buttons: Qt.LeftButton
    onClicked: Panels.toggle("power", root.screen, {})

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: Theme.icons.power
        color: Theme.text
        font.family: Theme.font.icon
        font.pixelSize: Theme.font.iconSize
    }
}
