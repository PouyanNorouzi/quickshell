import QtQuick
import qs.config

// A round icon button (media controls, "Clear all", dismiss). Inactive it is
// a panel-coloured disc; `checked` gives the accent fill. Hover adds the
// hover overlay. The tooltip is only exposed to accessibility for now.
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

    signal clicked

    // Enter/Space while selected (KeyNav).
    function keyActivate(): void {
        if (root.enabled)
            root.clicked();
    }

    readonly property bool lit: root.checked && root.enabled

    implicitWidth: Theme.controlSize.iconButton
    implicitHeight: Theme.controlSize.iconButton

    Accessible.role: Accessible.Button
    Accessible.name: root.tooltip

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
    Text {
        anchors.centerIn: parent
        text: root.icon
        color: !root.enabled ? Theme.muted : root.checked ? Theme.textOnAccent : Theme.text
        font.family: Theme.font.icon
        font.pixelSize: Theme.font.iconSize
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.enabled
        onClicked: root.clicked()
    }
}
