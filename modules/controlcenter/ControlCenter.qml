import QtQuick
import Quickshell
import qs.config
import qs.services

// STUB (wave 4a). The control center: toggles, sliders, focus card, media
// card, notifications (design: Control center). Grows from the top-right
// corner, Theme.size.controlCenterWidth wide; height = its content, the
// host keeps it on screen. On open, scroll to Panels.section
// ("notifications", "brightness" or "" for the top).
Item {
    id: root

    // Screen this surface is on (set by the host).
    required property ShellScreen screen
    // Most space the host can give this surface (px). If the content is
    // bigger, the host clips it: keep implicit size within these and scroll.
    required property int maxWidth
    required property int maxHeight

    implicitWidth: Theme.size.controlCenterWidth
    implicitHeight: Theme.surface.placeholderHeight

    Column {
        anchors.fill: parent
        anchors.margins: Theme.size.padding
        spacing: Theme.size.spacing

        Text {
            text: "Control center"
            color: Theme.muted
            font.family: Theme.font.ui
            font.pixelSize: Theme.font.label
            font.weight: Theme.font.semibold
            font.capitalization: Font.AllUppercase
        }
        Text {
            text: Panels.section === "" ? "Placeholder" : "Section: " + Panels.section
            color: Theme.text
            font.family: Theme.font.ui
            font.pixelSize: Theme.font.body
        }
    }
}
