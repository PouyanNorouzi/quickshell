import QtQuick
import Quickshell
import qs.config
import qs.services

// STUB (wave 4a). Volume mixer popout under the volume icon: output and
// input device, a slider per app stream, mute (reads Audio).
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
            text: "Mixer"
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
