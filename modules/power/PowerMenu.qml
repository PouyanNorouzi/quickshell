import QtQuick
import Quickshell
import qs.config
import qs.services

// STUB (wave 4b). Power menu from the centre of the bar: Session.actions,
// arrows + Enter, a second Enter for actions with `confirm`.
Item {
    id: root

    // Screen this surface is on (set by the host).
    required property ShellScreen screen

    implicitWidth: Theme.surface.powerMenuWidth
    implicitHeight: Theme.surface.placeholderHeight

    Column {
        anchors.fill: parent
        anchors.margins: Theme.size.padding
        spacing: Theme.size.spacing

        Text {
            text: "Power"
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
