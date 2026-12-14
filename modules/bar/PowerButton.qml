import QtQuick
import Quickshell
import qs.config
import qs.services

// STUB (wave 3). Power icon; click toggles the power menu.
Item {
    id: root

    // Screen of the bar this widget is in.
    required property ShellScreen screen

    implicitWidth: icon.implicitWidth
    implicitHeight: icon.implicitHeight

    Text {
        id: icon
        text: Theme.icons.power
        color: Theme.text
        font.family: Theme.font.icon
        font.pixelSize: Theme.font.iconSize
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: Panels.toggle("power", root.screen, {})
    }
}
