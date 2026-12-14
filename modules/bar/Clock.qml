import QtQuick
import Quickshell
import qs.config
import qs.services

// HH:MM in the mono font, then the date ("Sat 5 Dec") in muted. Click
// toggles the calendar on this screen.
Item {
    id: root

    // Screen of the bar this widget is in.
    required property ShellScreen screen

    implicitWidth: row.implicitWidth + 2 * Theme.bar.itemPadX
    implicitHeight: Theme.bar.itemHeight

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.bar.itemRadius
        color: area.containsMouse ? Theme.panel : Theme.transparent
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.size.spacing

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatTime(clock.date, "HH:mm")
            color: Theme.text
            font.family: Theme.font.mono
            font.pixelSize: Theme.font.bar
            font.weight: Theme.font.semibold
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatDate(clock.date, "ddd d MMM")
            color: Theme.muted
            font.family: Theme.font.ui
            font.pixelSize: Theme.font.bar
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onClicked: Panels.toggle("calendar", root.screen, {})
    }
}
