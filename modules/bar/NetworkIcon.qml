import QtQuick
import Quickshell
import qs.config
import qs.services

// STUB (wave 3). Network icon: Wi-Fi strength, wired or disconnected
// (warning). Click toggles the Wi-Fi list popout (only when Network.hasWifi).
Item {
    id: root

    // Screen of the bar this widget is in.
    required property ShellScreen screen

    implicitWidth: icon.implicitWidth
    implicitHeight: icon.implicitHeight

    Text {
        id: icon
        text: !Network.connected ? Theme.icons.disconnected : Network.wifiConnected ? Theme.icons.wifiStrength[Math.round(Network.strength / 100 * (Theme.icons.wifiStrength.length - 1))] : Theme.icons.wired
        color: Network.connected ? Theme.text : Theme.warning
        font.family: Theme.font.icon
        font.pixelSize: Theme.font.iconSize
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: Panels.togglePopout("wifi", root.screen, root, null)
    }
}
