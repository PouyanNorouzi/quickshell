import QtQuick
import qs.config

// Small uppercase muted section label used inside popouts.
Text {
    color: Theme.muted
    font.family: Theme.font.ui
    font.pixelSize: Theme.font.label
    font.weight: Theme.font.semibold
    font.capitalization: Font.AllUppercase
}
