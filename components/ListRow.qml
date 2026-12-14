import QtQuick
import qs.config

// STUB (wave 3, components). A row in a list: notifications, Wi-Fi
// networks, audio devices, power menu items, launcher results.
Item {
    id: root

    // Nerd Font glyph, or an image URL in `image` (image wins if set).
    property string icon: ""
    property string image: ""
    property string title: ""
    property string subtitle: ""
    // Small text on the right (time, signal, "Connected").
    property string trailing: ""
    // Accent selection (launcher best match, current device).
    property bool highlighted: false
    // Keyboard selection: 2 px text outline.
    property bool selected: false
    // Shows a dismiss button (notification history).
    property bool dismissable: false

    // Click or Enter.
    signal activated
    // The dismiss button was clicked.
    signal dismissRequested

    implicitWidth: Theme.surface.popoutWidth
    implicitHeight: Theme.controlSize.rowHeight

    Rectangle {
        anchors.fill: parent
        color: root.highlighted ? Theme.accent : Theme.panel
        border.width: root.selected ? Theme.size.selectionOutline : 0
        border.color: Theme.text
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        x: Theme.size.padding
        text: root.title
        color: root.highlighted ? Theme.textOnAccent : Theme.text
        font.family: Theme.font.ui
        font.pixelSize: Theme.font.body
    }
    MouseArea {
        anchors.fill: parent
        enabled: root.enabled
        onClicked: root.activated()
    }
}
