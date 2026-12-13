import QtQuick
import Quickshell
import qs.config
import qs.services

// STUB (wave 3). DDC brightness icon for `monitor`: scroll steps
// Brightness, click opens the control center at the brightness sliders.
// Shown disabled (muted, no scroll) while Brightness.available is false.
Item {
    id: root

    // Screen of the bar this widget is in.
    required property ShellScreen screen
    // Real monitor name (the screen's role), e.g. "DP-1".
    required property string monitor

    implicitWidth: icon.implicitWidth
    implicitHeight: icon.implicitHeight

    Text {
        id: icon
        text: Theme.icons.brightness
        color: Brightness.available ? Theme.text : Theme.muted
        font.family: Theme.font.icon
        font.pixelSize: Theme.font.iconSize
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: Panels.toggle("controlcenter", root.screen, {
            section: "brightness"
        })
    }
}
