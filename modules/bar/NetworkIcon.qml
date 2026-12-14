import QtQuick
import Quickshell
import qs.config
import qs.services

// Network icon: disconnected (warning), wired, or Wi-Fi strength. Wi-Fi
// states never show on a machine without a Wi-Fi device, and then the icon
// has no click and no hover fill.
BarPill {
    id: root

    // Screen of the bar this widget is in.
    required property ShellScreen screen

    readonly property string glyph: {
        if (Network.wired)
            return Theme.icons.wired;
        if (Network.hasWifi && Network.wifiConnected) {
            const levels = Theme.icons.wifiStrength;
            return levels[Math.max(0, Math.min(levels.length - 1, Math.round(Network.strength / 100 * (levels.length - 1))))];
        }
        return Theme.icons.disconnected;
    }

    interactive: Network.hasWifi
    buttons: Qt.LeftButton
    onClicked: Panels.togglePopout("wifi", root.screen, root, null)

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root.glyph
        color: Network.wired || Network.wifiConnected ? Theme.text : Theme.warning
        font.family: Theme.font.icon
        font.pixelSize: Theme.font.iconSize
    }
}
