import QtQuick
import qs.config

// STUB (wave 3, components). A horizontal slider with an icon and a value
// label, for volume, mic and brightness. The owner binds `value` to a
// service and writes back on `moved`.
Item {
    id: root

    // 0..1.
    property real value: 0
    // Nerd Font glyph on the left.
    property string icon: ""
    // Text on the right, e.g. "62" or "DP-1".
    property string valueText: ""
    // Keyboard selection: 2 px text outline.
    property bool selected: false

    // The user dragged, clicked or used the keys; `value` is the new 0..1 value.
    signal moved(real value)

    implicitWidth: Theme.size.controlCenterWidth
    implicitHeight: Theme.controlSize.sliderHeight

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: Theme.controlSize.sliderTrack
        color: Theme.track
        border.width: root.selected ? Theme.size.selectionOutline : 0
        border.color: Theme.text

        Rectangle {
            width: parent.width * Math.max(0, Math.min(1, root.value))
            height: parent.height
            color: root.enabled ? Theme.accent : Theme.muted
        }
    }
    MouseArea {
        anchors.fill: parent
        enabled: root.enabled
        onClicked: mouse => root.moved(Math.max(0, Math.min(1, mouse.x / width)))
    }
}
