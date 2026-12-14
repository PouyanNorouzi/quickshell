import QtQuick
import qs.config

// A small keycap with a letter, e.g. the shortcut hint on a control center
// tile. Visible only while `shown` (the owner binds it to "Alt held").
Item {
    id: root

    property string letter: ""
    // Visible only while this is true.
    property bool shown: false

    visible: shown
    implicitWidth: Theme.controlSize.keycap
    implicitHeight: Theme.controlSize.keycap

    Rectangle {
        anchors.fill: parent
        radius: Theme.keycapRadius
        color: Theme.frame
        border.width: Theme.hairline
        border.color: Theme.outline
    }
    Text {
        anchors.centerIn: parent
        text: root.letter.toUpperCase()
        color: Theme.text
        font.family: Theme.font.mono
        font.weight: Theme.font.semibold
        font.pixelSize: Theme.font.label
    }
}
