import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.components

// Media card popout under the media title in the bar: the shared media
// player card inside the popout padding.
Item {
    id: root

    // Screen this surface is on (set by the host).
    required property ShellScreen screen
    // Most space the host can give this surface (px). If the content is
    // bigger, the host clips it: keep implicit size within these and scroll.
    required property int maxWidth
    required property int maxHeight

    implicitWidth: Theme.surface.popoutWidth
    implicitHeight: player.implicitHeight + 2 * Theme.size.padding

    MediaPlayer {
        id: player
        anchors.fill: parent
        anchors.margins: Theme.size.padding
    }
}
