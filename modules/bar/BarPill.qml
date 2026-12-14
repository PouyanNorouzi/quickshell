import QtQuick
import qs.config

// Shared shell of every clickable bar item: a pill Theme.bar.itemHeight tall
// with Theme.bar.itemPadX padding on each side, a Theme.panel fill on hover
// and mouse handling. Children go into the content row. `interactive: false`
// gives no hover fill and no input (item does nothing on click).
Item {
    id: root

    default property alias content: row.data
    property bool interactive: true
    property int contentSpacing: Theme.bar.itemGap
    readonly property bool hovered: area.containsMouse && interactive
    property int buttons: Qt.LeftButton | Qt.RightButton

    // button is a Qt.MouseButton.
    signal clicked(int button)
    // Raw angleDelta of one wheel event.
    signal scrolled(int dx, int dy)
    // One step per 120 units of vertical wheel travel: +1 up, -1 down.
    signal stepped(int direction)

    implicitWidth: row.implicitWidth + 2 * Theme.bar.itemPadX
    implicitHeight: Theme.bar.itemHeight

    Rectangle {
        anchors.fill: parent
        radius: Theme.bar.itemRadius
        color: root.hovered ? Theme.panel : Theme.transparent
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: root.contentSpacing
    }

    MouseArea {
        id: area
        property real acc: 0
        anchors.fill: parent
        enabled: root.interactive
        hoverEnabled: true
        acceptedButtons: root.buttons
        onClicked: mouse => root.clicked(mouse.button)
        onWheel: wheel => {
            root.scrolled(wheel.angleDelta.x, wheel.angleDelta.y);
            acc += wheel.angleDelta.y;
            while (Math.abs(acc) >= 120) {
                const dir = acc > 0 ? 1 : -1;
                acc -= dir * 120;
                root.stepped(dir);
            }
            wheel.accepted = true;
        }
    }
}
