import QtQuick
import qs.config

// A round icon button without a fill, for list rows (forget a device). Muted
// glyph; `accentRow` draws it for an accent-filled row.
Item {
    id: root

    // Nerd Font glyph.
    property string icon: ""
    // Accessible name.
    property string tooltip: ""
    // The row behind is accent-filled: glyph in textOnAccent.
    property bool accentRow: false

    signal clicked

    implicitWidth: Theme.controlSize.iconButton
    implicitHeight: Theme.controlSize.iconButton

    Accessible.role: Accessible.Button
    Accessible.name: root.tooltip

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: area.containsMouse ? Theme.hover : Theme.transparent
    }
    Text {
        anchors.centerIn: parent
        text: root.icon
        color: root.accentRow ? Theme.textOnAccent : Theme.muted
        font.family: Theme.font.icon
        font.pixelSize: Theme.font.iconSize
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }
}
