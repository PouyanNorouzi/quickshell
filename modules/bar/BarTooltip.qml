import QtQuick
import qs.config

// Small card drawn by its parent widget (no surface, no input). Place it
// with x/y; it shows while `shown` and `text` is not empty.
Rectangle {
    id: root

    property string text
    property bool shown: false

    visible: shown && text !== ""
    z: Theme.tooltipZ
    width: label.implicitWidth + 2 * Theme.size.padding
    height: label.implicitHeight + Theme.size.spacing * 2
    radius: Theme.bar.itemRadius
    color: Theme.panel

    Text {
        id: label
        anchors.centerIn: parent
        text: root.text
        color: Theme.text
        font.family: Theme.font.ui
        font.pixelSize: Theme.font.secondary
    }
}
