import QtQuick
import Quickshell
import qs.config
import qs.services

// STUB (wave 3). HH:MM in the mono font, then the date ("Sat 5 Dec") in
// muted. Click toggles the calendar on this screen.
Item {
    id: root

    // Screen of the bar this widget is in.
    required property ShellScreen screen

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    Row {
        id: row
        spacing: Theme.size.spacing

        Text {
            text: "--:--"
            color: Theme.text
            font.family: Theme.font.mono
            font.pixelSize: Theme.font.bar
            font.weight: Theme.font.semibold
        }
        Text {
            text: "Date"
            color: Theme.muted
            font.family: Theme.font.ui
            font.pixelSize: Theme.font.bar
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: Panels.toggle("calendar", root.screen, {})
    }
}
