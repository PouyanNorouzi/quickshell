import QtQuick
import Quickshell
import qs.config
import qs.services

// STUB (wave 4b). Placeholder calendar: a minimal month grid with today
// highlighted, until the calendar design exists. Opens under the clock
// (top centre).
Item {
    id: root

    // Screen this surface is on (set by the host).
    required property ShellScreen screen

    implicitWidth: Theme.surface.calendarWidth
    implicitHeight: Theme.surface.placeholderHeight

    Column {
        anchors.fill: parent
        anchors.margins: Theme.size.padding
        spacing: Theme.size.spacing

        Text {
            text: "Calendar"
            color: Theme.muted
            font.family: Theme.font.ui
            font.pixelSize: Theme.font.label
            font.weight: Theme.font.semibold
            font.capitalization: Font.AllUppercase
        }
        Text {
            text: "Placeholder"
            color: Theme.text
            font.family: Theme.font.ui
            font.pixelSize: Theme.font.body
        }
    }
}
