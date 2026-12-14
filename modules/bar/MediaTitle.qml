import QtQuick
import Quickshell
import qs.config
import qs.services

// STUB (wave 3). "Artist — Title" elided at about Theme.size.mediaMaxChars
// characters; hidden without a player. Click toggles the media card popout.
Item {
    id: root

    // Screen of the bar this widget is in.
    required property ShellScreen screen

    visible: Media.available
    implicitWidth: label.implicitWidth
    implicitHeight: label.implicitHeight

    Text {
        id: label
        text: Media.artist + " — " + Media.title
        color: Theme.muted
        font.family: Theme.font.ui
        font.pixelSize: Theme.font.bar
    }

    MouseArea {
        anchors.fill: parent
        onClicked: Panels.togglePopout("media", root.screen, root, null)
    }
}
