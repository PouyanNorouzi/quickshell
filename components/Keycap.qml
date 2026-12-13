import QtQuick
import qs.config

// STUB (wave 3, components). A small keycap with a letter, shown on control
// center tiles only while Alt is held.
Item {
    id: root

    property string letter: ""
    // Visible only while this is true (the owner binds it to "Alt held").
    property bool shown: false

    visible: shown
    implicitWidth: label.implicitWidth + Theme.size.spacing
    implicitHeight: label.implicitHeight

    Rectangle {
        anchors.fill: parent
        color: Theme.hover
    }
    Text {
        id: label
        anchors.centerIn: parent
        text: root.letter.toUpperCase()
        color: Theme.muted
        font.family: Theme.font.mono
        font.pixelSize: Theme.font.label
    }
}
