import QtQuick
import Quickshell
import qs.config
import qs.services

// STUB (wave 3). System tray icons (Quickshell.Services.SystemTray):
// left-click activates the app, right-click toggles its menu as the "tray"
// popout: Panels.togglePopout("tray", screen, iconItem, trayItem).
Item {
    id: root

    // Screen of the bar this widget is in.
    required property ShellScreen screen

    implicitWidth: icon.implicitWidth
    implicitHeight: icon.implicitHeight

    Text {
        id: icon
        text: Theme.icons.trayFallback
        color: Theme.muted
        font.family: Theme.font.icon
        font.pixelSize: Theme.font.iconSize
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: Panels.togglePopout("tray", root.screen, root, null)
    }
}
