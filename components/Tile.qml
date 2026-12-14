import QtQuick
import qs.config

// A toggle tile for the control center grid: icon, label and an optional
// sublabel. Accent fill while `checked`. Two of them make a grid row.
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

    // Enter/Space or the letter shortcut (KeyNav, the control center).
    function keyActivate(): void {
        if (root.interactive)
            root.activated();
    }

    readonly property bool lit: root.checked && root.enabled
    readonly property bool interactive: root.enabled && !root.readOnly
    readonly property color fg: !root.enabled ? Theme.muted : root.lit ? Theme.textOnAccent : Theme.text
    readonly property color dim: root.lit ? Theme.textOnAccent : Theme.muted

    implicitWidth: (Theme.size.controlCenterWidth - Theme.size.spacing) / 2
    implicitHeight: Theme.controlSize.tileHeight

    Rectangle {
        id: card
        anchors.fill: parent
        radius: Theme.cardRadius
        color: root.lit ? Theme.accent : Theme.panel
        border.width: root.selected ? Theme.size.selectionOutline : 0
        border.color: Theme.text
    }
    Rectangle {
        anchors.fill: parent
        radius: Theme.cardRadius
        color: Theme.hover
        visible: area.containsMouse && root.interactive
    }
    Text {
        id: glyph
        anchors.left: parent.left
        anchors.leftMargin: Theme.size.padding
        anchors.verticalCenter: parent.verticalCenter
        width: Theme.font.iconSize
        horizontalAlignment: Text.AlignHCenter
        text: root.icon
        color: root.fg
        font.family: Theme.font.icon
        font.pixelSize: Theme.font.iconSize
    }
    Column {
        anchors.left: glyph.right
        anchors.leftMargin: Theme.size.spacing
        anchors.right: parent.right
        anchors.rightMargin: Theme.size.padding
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.size.spacing / 2

        Text {
            width: parent.width
            text: root.label
            elide: Text.ElideRight
            color: root.fg
            font.family: Theme.font.ui
            font.weight: Theme.font.medium
            font.pixelSize: Theme.font.body
        }
        Text {
            width: parent.width
            visible: root.sublabel !== ""
            text: root.sublabel
            elide: Text.ElideRight
            color: root.enabled ? root.dim : Theme.muted
            font.family: Theme.font.ui
            font.pixelSize: Theme.font.secondary
        }
    }
    Keycap {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: Theme.size.spacing / 2
        letter: root.shortcut
        shown: root.showHint
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.interactive
        onClicked: root.activated()
    }
}
