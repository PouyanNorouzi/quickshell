import QtQuick
import Quickshell
import qs.config
import qs.services

// STUB (wave 4a). Menu of a tray item as an attached popout. The
// SystemTrayItem is Panels.payload.
Item {
    id: root

    // Screen this surface is on (set by the host).
    required property ShellScreen screen

    implicitWidth: Theme.surface.popoutWidth
    implicitHeight: Theme.surface.placeholderHeight

    Column {
        anchors.fill: parent
        anchors.margins: Theme.size.padding
        spacing: Theme.size.spacing

        Text {
            text: "Tray menu"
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
