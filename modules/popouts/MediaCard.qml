import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.components

// Media card popout under the media title in the bar: the shared media
// player card inside the popout padding. Keys: ←/→/Tab select previous,
// play/pause or next; Enter/Space presses it.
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

    focus: true
    Keys.onPressed: event => {
        event.accepted = nav.handle(event.key, event.modifiers, event.isAutoRepeat);
    }

    KeyNav {
        id: nav
        live: Panels.isOpen("media", root.screen)
        collect: () => player.navItems
        onKeyFed: (key, modifiers) => nav.handle(key, modifiers, false)
    }

    MediaPlayer {
        id: player
        anchors.fill: parent
        anchors.margins: Theme.size.padding
    }
}
