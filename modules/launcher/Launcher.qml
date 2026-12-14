import QtQuick
import Quickshell
import qs.config
import qs.services

// STUB (wave 4b). App launcher rising from the bottom edge, centred,
// Theme.size.launcherWidth wide: search field at the bottom, results above
// (reads Apps). needsKeyboard: the overlay takes keyboard focus while open.
Item {
    id: root

    // Screen this surface is on (set by the host).
    required property ShellScreen screen
    // Most space the host can give this surface (px). If the content is
    // bigger, the host clips it: keep implicit size within these and scroll.
    required property int maxWidth
    required property int maxHeight

    // The launcher always needs typing.
    readonly property bool needsKeyboard: true

    implicitWidth: Theme.size.launcherWidth
    implicitHeight: Theme.surface.placeholderHeight

    Column {
        anchors.fill: parent
        anchors.margins: Theme.size.padding
        spacing: Theme.size.spacing

        Text {
            text: "Launcher"
            color: Theme.muted
            font.family: Theme.font.ui
            font.pixelSize: Theme.font.label
            font.weight: Theme.font.semibold
            font.capitalization: Font.AllUppercase
        }
        TextInput {
            width: parent.width
            focus: true
            color: Theme.text
            font.family: Theme.font.ui
            font.pixelSize: Theme.font.body
        }
    }
}
