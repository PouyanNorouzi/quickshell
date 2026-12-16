import QtQuick
import qs.config

// A round icon button (media controls, "Clear all", dismiss). Inactive it is
// a panel-coloured disc; `checked` gives the accent fill. Hover adds the
// hover overlay. The tooltip is only exposed to accessibility for now.
// With `text` (and optionally `trailingIcon`) it is a pill of the same
// height: icon, text, trailing glyph (the control center's Power › button).
Item {
    id: root

    // Nerd Font glyph.
    property string icon: ""
    // Accent look (e.g. play while playing).
    property bool checked: false
    // Tooltip text ("" for none). Used as the accessible name for now.
    property string tooltip: ""
    // Keyboard selection: 2 px text outline.
    property bool selected: false
    // Optional text after the icon; the button widens into a pill.
    property string text: ""
    // Optional glyph after the text (e.g. Theme.icons.chevronRight).
    property string trailingIcon: ""

    signal clicked

    // Enter/Space while selected (KeyNav).
    function keyActivate(): void {
        if (root.enabled)
            root.clicked();
    }

    readonly property bool lit: root.checked && root.enabled
    readonly property bool wide: root.text !== "" || root.trailingIcon !== ""
    readonly property color fg: !root.enabled ? Theme.muted : root.checked ? Theme.textOnAccent : Theme.text

    implicitWidth: root.wide ? content.implicitWidth + 2 * Theme.iconButtonPadX : Theme.controlSize.iconButton
    implicitHeight: Theme.controlSize.iconButton

    Accessible.role: Accessible.Button
    Accessible.name: root.tooltip !== "" ? root.tooltip : root.text

    Rectangle {
        id: disc
        anchors.fill: parent
        radius: height / 2
        color: root.lit ? Theme.accent : Theme.panel
        border.width: root.selected ? Theme.size.selectionOutline : 0
        border.color: Theme.text
    }
    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Theme.hover
        visible: area.containsMouse && root.enabled
    }
    Row {
        id: content
        anchors.centerIn: parent
        height: parent.height
        spacing: Theme.iconButtonGap

        Text {
            visible: root.icon !== ""
            height: parent.height
            verticalAlignment: Text.AlignVCenter
            text: root.icon
            color: root.fg
            font.family: Theme.font.icon
            font.pixelSize: Theme.font.iconSize
        }
        Text {
            visible: root.text !== ""
            height: parent.height
            verticalAlignment: Text.AlignVCenter
            text: root.text
            color: root.fg
            font.family: Theme.font.ui
            font.weight: Theme.font.medium
            font.pixelSize: Theme.font.body
        }
        Text {
            visible: root.trailingIcon !== ""
            height: parent.height
            verticalAlignment: Text.AlignVCenter
            text: root.trailingIcon
            color: root.fg
            font.family: Theme.font.icon
            font.pixelSize: Theme.font.iconSize
        }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.enabled
        onClicked: root.clicked()
    }
}
