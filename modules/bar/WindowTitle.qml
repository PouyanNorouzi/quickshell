import QtQuick
import Quickshell
import qs.config
import qs.services

// STUB (wave 3). Title of the focused window in muted, elided at about
// Theme.size.titleMaxChars characters, with the app icon if available.
Item {
    id: root

    // Screen of the bar this widget is in.
    required property ShellScreen screen

    implicitWidth: label.implicitWidth
    implicitHeight: label.implicitHeight

    Text {
        id: label
        text: Hypr.activeTitle === "" ? "Window title" : Hypr.activeTitle
        color: Theme.muted
        font.family: Theme.font.ui
        font.pixelSize: Theme.font.bar
    }
}
