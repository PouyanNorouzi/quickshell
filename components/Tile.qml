import QtQuick
import qs.config

// A toggle tile for the control center grid: icon, label and an optional
// sublabel. Accent fill while `checked`. Two of them make a grid row.
// With `split` the tile gets a `›` part at its right end, behind a faint
// divider: it fires `expanded` (the Bluetooth tile opens its page) and is its
// own keyboard stop, `expandItem`. `expandIcon` adds a glyph before the `›`
// (the Lock tile's power icon); the part widens to fit it.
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
    // Shows the `›` part at the right end.
    property bool split: false
    // Optional glyph shown before the `›` in the split part.
    property string expandIcon: ""

    // Click or Enter/Space; not emitted while disabled or readOnly.
    signal activated
    // The `›` part was clicked or Enter/Space ran on it (split tiles).
    signal expanded

    // Enter/Space or the letter shortcut (KeyNav, the control center).
    function keyActivate(): void {
        if (root.interactive)
            root.activated();
    }

    // The `›` part as a keyboard item for KeyNav (own `selected` outline).
    readonly property Item expandItem: expandPart
    // Width of the `›` part, 0 without `split`.
    readonly property real splitWidth: root.split ? Theme.tileSplitWidth + (root.expandIcon !== "" ? Theme.tileSplitIconExtra : 0) : 0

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
    // Hover overlays: one per part, each clipped out of the full rounded
    // card so the inner edge of a split tile stays straight.
    Item {
        width: root.width - root.splitWidth
        height: root.height
        clip: true
        Rectangle {
            width: root.width
            height: root.height
            radius: Theme.cardRadius
            color: Theme.hover
            visible: area.containsMouse && root.interactive
        }
    }
    Item {
        visible: root.split
        x: root.width - root.splitWidth
        width: root.splitWidth
        height: root.height
        clip: true
        Rectangle {
            x: -parent.x
            width: root.width
            height: root.height
            radius: Theme.cardRadius
            color: Theme.hover
            visible: expandArea.containsMouse && expandPart.enabled
        }
    }
    Rectangle {
        visible: root.split
        x: root.width - root.splitWidth
        y: Theme.tileSplitInset
        width: Theme.hairline
        height: root.height - 2 * Theme.tileSplitInset
        color: root.lit ? Theme.tileDividerOnAccent : Theme.separator
    }
    Row {
        visible: root.split
        x: root.width - root.splitWidth + (root.splitWidth - width) / 2
        height: root.height
        spacing: Theme.tileSplitIconGap

        Text {
            visible: root.expandIcon !== ""
            height: parent.height
            verticalAlignment: Text.AlignVCenter
            text: root.expandIcon
            color: root.fg
            font.family: Theme.font.icon
            font.pixelSize: Theme.font.iconSize
        }
        Text {
            height: parent.height
            verticalAlignment: Text.AlignVCenter
            text: Theme.icons.chevronRight
            color: root.fg
            font.family: Theme.font.icon
            font.pixelSize: Theme.font.iconSize
        }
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
        anchors.rightMargin: Theme.size.padding + root.splitWidth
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
        anchors.rightMargin: Theme.size.spacing / 2 + root.splitWidth
        letter: root.shortcut
        shown: root.showHint
    }
    MouseArea {
        id: area
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: root.width - root.splitWidth
        hoverEnabled: true
        enabled: root.interactive
        onClicked: root.activated()
    }
    // The `›` part: its own selection outline and click area.
    Item {
        id: expandPart
        // Keyboard selection (KeyNav) of this part: 2 px text outline.
        property bool selected: false
        // Enter/Space while selected (KeyNav).
        function keyActivate(): void {
            if (root.split && root.enabled)
                root.expanded();
        }
        visible: root.split
        x: root.width - root.splitWidth
        width: root.splitWidth
        height: root.height

        Rectangle {
            anchors.fill: parent
            radius: Theme.cardRadius
            color: Theme.transparent
            border.width: expandPart.selected ? Theme.size.selectionOutline : 0
            border.color: Theme.text
        }
        MouseArea {
            id: expandArea
            anchors.fill: parent
            hoverEnabled: true
            enabled: root.split && root.enabled
            onClicked: root.expanded()
        }
    }
}
