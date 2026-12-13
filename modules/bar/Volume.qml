import QtQuick
import Quickshell
import qs.config
import qs.services

// STUB (wave 3). Volume icon: scroll changes Audio volume by 5 %, click
// toggles the mixer popout under it, warning colour while muted.
Item {
    id: root

    // Screen of the bar this widget is in.
    required property ShellScreen screen

    implicitWidth: icon.implicitWidth
    implicitHeight: icon.implicitHeight

    Text {
        id: icon
        text: Audio.muted ? Theme.icons.volumeMuted : Theme.icons.volumeHigh
        color: Audio.muted ? Theme.warning : Theme.text
        font.family: Theme.font.icon
        font.pixelSize: Theme.font.iconSize
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: Panels.togglePopout("mixer", root.screen, root, null)
    }
}
