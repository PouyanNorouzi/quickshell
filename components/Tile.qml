import QtQuick
import qs.config

// STUB (wave 3, components). A toggle tile for the control center grid:
// icon, label, optional sub-label; accent fill while `checked`.
Item {
    id: root

    // Nerd Font glyph.
    property string icon: ""
    property string label: ""
    // Second line, e.g. a device name or "Following bedtime".
    property string sublabel: ""
    // On: accent fill, content in textOnAccent.
    property bool checked: false
    // Shown but clicks, Enter/Space and the shortcut do nothing (night light
    // during a calendar preset). Use `enabled: false` for unavailable.
    property bool readOnly: false
    // Letter shortcut shown on a Keycap while `showHint` (Alt held).
    property string shortcut: ""
    property bool showHint: false
    // Keyboard selection: 2 px text outline.
    property bool selected: false

    // Click or Enter/Space; not emitted while disabled or readOnly.
    signal activated

    implicitWidth: Theme.size.controlCenterWidth / 2
    implicitHeight: Theme.controlSize.tileHeight

    Rectangle {
        anchors.fill: parent
        color: root.checked && root.enabled ? Theme.accent : Theme.panel
        border.width: root.selected ? Theme.size.selectionOutline : 0
        border.color: Theme.text
    }
    Text {
        anchors.centerIn: parent
        text: root.label
        color: !root.enabled ? Theme.muted : root.checked ? Theme.textOnAccent : Theme.text
        font.family: Theme.font.ui
        font.pixelSize: Theme.font.body
    }
    MouseArea {
        anchors.fill: parent
        enabled: root.enabled && !root.readOnly
        onClicked: root.activated()
    }
}
