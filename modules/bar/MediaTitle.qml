import QtQuick
import Quickshell
import qs.config
import qs.services

// "Artist — Title" (title alone without an artist), cut at about
// Theme.size.mediaMaxChars characters. Hidden without a player. Click
// toggles the media card popout.
BarPill {
    id: root

    // Screen of the bar this widget is in.
    required property ShellScreen screen

    readonly property string full: Media.artist !== "" ? Media.artist + " — " + Media.title : Media.title
    readonly property int maxChars: Theme.size.mediaMaxChars

    visible: Media.available && full !== ""
    buttons: Qt.LeftButton
    onClicked: Panels.togglePopout("media", root.screen, root, null)

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root.full.length > root.maxChars ? root.full.substring(0, root.maxChars - 1).replace(/\s+$/, "") + "…" : root.full
        color: Theme.muted
        font.family: Theme.font.ui
        font.pixelSize: Theme.font.bar
    }
}
