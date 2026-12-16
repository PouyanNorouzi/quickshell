import QtQuick
import Quickshell
import qs.config
import qs.services

// 12-hour time ("5:07 PM") in the mono font, then the date ("Sat 5 Dec") in
// muted. Click toggles the calendar on this screen.
BarPill {
    id: root

    // Screen of the bar this widget is in.
    required property ShellScreen screen

    contentSpacing: Theme.size.spacing
    buttons: Qt.LeftButton
    onClicked: Panels.toggle("calendar", root.screen, {})

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: Qt.formatTime(clock.date, "h:mm AP")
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
