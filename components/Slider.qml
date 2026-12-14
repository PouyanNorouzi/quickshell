import QtQuick
import qs.config

// A horizontal slider with an icon and a value label, for volume, mic and
// brightness. The owner binds `value` to a service and writes back on
// `moved`: this item never changes its own `value`.
Item {
    id: root

    // 0..1.
    property real value: 0
    // Nerd Font glyph on the left.
    property string icon: ""
    // Text on the right, e.g. "62" or "DP-1".
    property string valueText: ""
    // Optional small caption under the value text (e.g. a monitor name).
    property string label: ""
    // Keyboard selection: 2 px text outline.
    property bool selected: false

    // The user dragged, clicked or used the keys; `value` is the new 0..1 value.
    signal moved(real value)
    // Enter/Space while selected (the owner decides, e.g. mute).
    signal activated

    // ←/→ while selected (KeyNav): one step, Shift (fine) a small one.
    // Rounded to a whole percent.
    function keyStep(direction: int, fine: bool): bool {
        if (!root.enabled)
            return false;
        const step = fine ? Theme.keyNav.sliderFineStep : Theme.keyNav.sliderStep;
        const next = Math.round((root.fraction + direction * step) * 100) / 100;
        root.moved(Math.max(0, Math.min(1, next)));
        return true;
    }
    function keyActivate(): void {
        if (root.enabled)
            root.activated();
    }

    readonly property real fraction: Math.max(0, Math.min(1, root.value))
    readonly property color fg: root.enabled ? Theme.text : Theme.muted

    implicitWidth: Theme.size.controlCenterWidth
    implicitHeight: Theme.controlSize.sliderHeight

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
        id: valueLabel
        anchors.right: parent.right
        anchors.rightMargin: Theme.size.padding
        anchors.verticalCenter: parent.verticalCenter
        width: Theme.sliderValueWidth

        Text {
            width: parent.width
            visible: text !== "" || root.label === ""
            horizontalAlignment: Text.AlignRight
            text: root.valueText
            color: root.fg
            font.family: Theme.font.mono
            font.weight: Theme.font.semibold
            font.pixelSize: Theme.font.secondary
        }
        Text {
            width: parent.width
            visible: root.label !== ""
            horizontalAlignment: Text.AlignRight
            text: root.label
            color: Theme.muted
            font.family: Theme.font.mono
            font.pixelSize: Theme.font.label
        }
    }
    Rectangle {
        id: track
        anchors.left: glyph.right
        anchors.leftMargin: Theme.size.padding
        anchors.right: valueLabel.left
        anchors.rightMargin: Theme.size.spacing
        anchors.verticalCenter: parent.verticalCenter
        height: Theme.sliderTrackHeight
        radius: height / 2
        color: Theme.track

        Rectangle {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: parent.width * root.fraction
            radius: track.radius
            color: root.enabled ? Theme.accent : Theme.muted
        }
    }
    // Keyboard selection outline around the whole row (transparent inside),
    // tall enough to clear a two-line value label.
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        height: Math.max(root.height, valueLabel.height + 2 * Theme.keyNav.textButtonPad)
        radius: Theme.cardRadius
        color: Theme.transparent
        border.width: root.selected ? Theme.size.selectionOutline : 0
        border.color: Theme.text
    }
    // The whole height of the slider is the hit area; the x range is the track.
    MouseArea {
        anchors.left: track.left
        anchors.right: track.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        enabled: root.enabled
        onPressed: mouse => root.moved(Math.max(0, Math.min(1, mouse.x / track.width)))
        onPositionChanged: mouse => {
            if (pressed)
                root.moved(Math.max(0, Math.min(1, mouse.x / track.width)));
        }
    }
}
