import QtQuick
import qs.config
import qs.components

// A card with an optional name line and a slider whose glyph is a mute
// button (master volume and per-app streams in the mixer). Never sets its
// own value: bind `value`, write back on `moved`.
Rectangle {
    id: root

    property string name: ""
    // App icon image URL (optional).
    property string image: ""
    property real value: 0
    property string glyph: ""
    property color glyphColor: Theme.text

    signal moved(real value)
    signal muteClicked

    // Keyboard selection (KeyNav): 2 px text outline around the card.
    property bool selected: false
    // ←/→ move the slider, Enter/Space toggles mute.
    function keyStep(direction: int, fine: bool): bool {
        return slider.keyStep(direction, fine);
    }
    function keyActivate(): void {
        root.muteClicked();
    }

    implicitWidth: Theme.surface.popoutWidth
    implicitHeight: col.implicitHeight + Theme.size.spacing * 2
    radius: Theme.cardRadius
    color: Theme.panel
    border.width: root.selected ? Theme.size.selectionOutline : 0
    border.color: Theme.text

    Column {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0

        Row {
            visible: root.name !== ""
            x: Theme.size.padding
            height: visible ? Theme.rowIconSize - Theme.size.spacing : 0
            spacing: Theme.size.spacing

            Image {
                visible: root.image !== ""
                width: Theme.font.iconSize
                height: Theme.font.iconSize
                anchors.verticalCenter: parent.verticalCenter
                source: root.image
                sourceSize.width: Theme.font.iconSize
                sourceSize.height: Theme.font.iconSize
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, root.width - Theme.size.padding * 3 - Theme.font.iconSize)
                text: root.name
                elide: Text.ElideRight
                color: Theme.text
                font.family: Theme.font.ui
                font.weight: Theme.font.medium
                font.pixelSize: Theme.font.secondary
            }
        }
        Item {
            width: parent.width
            height: slider.implicitHeight

            Slider {
                id: slider
                anchors.fill: parent
                value: root.value
                valueText: "" + Math.round(root.value * 100)
                onMoved: v => root.moved(v)
            }
            // The slider's own glyph slot, drawn here so it can be warning
            // coloured and clicked.
            Text {
                x: Theme.size.padding
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.font.iconSize
                horizontalAlignment: Text.AlignHCenter
                text: root.glyph
                color: root.glyphColor
                font.family: Theme.font.icon
                font.pixelSize: Theme.font.iconSize
            }
            MouseArea {
                x: 0
                width: Theme.size.padding * 2 + Theme.font.iconSize
                height: parent.height
                onClicked: root.muteClicked()
            }
        }
    }
}
