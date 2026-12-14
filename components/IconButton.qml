import QtQuick
import qs.config

// STUB (wave 3, components). A round-ish icon button (media controls,
// "Clear all", dismiss). Hover gives the hover fill.
Item {
    id: root

    // Nerd Font glyph.
    property string icon: ""
    // Accent look (e.g. play while playing).
    property bool checked: false
    // Tooltip text ("" for none).
    property string tooltip: ""
    // Keyboard selection: 2 px text outline.
    property bool selected: false

    signal clicked

    implicitWidth: Theme.controlSize.iconButton
    implicitHeight: Theme.controlSize.iconButton

    Rectangle {
        anchors.fill: parent
        color: root.checked ? Theme.accent : Theme.transparent
        border.width: root.selected ? Theme.size.selectionOutline : 0
        border.color: Theme.text
    }
    Text {
        anchors.centerIn: parent
        text: root.icon
        color: !root.enabled ? Theme.muted : root.checked ? Theme.textOnAccent : Theme.text
        font.family: Theme.font.icon
        font.pixelSize: Theme.font.iconSize
    }
    MouseArea {
        anchors.fill: parent
        enabled: root.enabled
        onClicked: root.clicked()
    }
}
