import QtQuick
import Quickshell
import qs.config
import qs.services

// STUB (wave 4a). Wi-Fi list popout under the network icon (reads
// Network). Set needsKeyboard while the password field is shown so the
// host gives the overlay keyboard focus.
Item {
    id: root

    // Screen this surface is on (set by the host).
    required property ShellScreen screen
    // Most space the host can give this surface (px). If the content is
    // bigger, the host clips it: keep implicit size within these and scroll.
    required property int maxWidth
    required property int maxHeight

    // True while a password field is shown: the panel needs typing.
    property bool needsKeyboard: false

    implicitWidth: Theme.surface.popoutWidth
    implicitHeight: Theme.surface.placeholderHeight

    Column {
        anchors.fill: parent
        anchors.margins: Theme.size.padding
        spacing: Theme.size.spacing

        Text {
            text: "Wi-Fi"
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
