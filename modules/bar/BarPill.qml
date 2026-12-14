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
    // False for items that use the raw `scrolled` delta (tray) and need no
    // stepping.
    property bool stepWheel: true
    // angleDelta of one classic mouse-wheel notch (Qt reports 120 per notch).
    readonly property int wheelNotch: 120

    // button is a Qt.MouseButton.
    signal clicked(int button)
    // Raw angleDelta of one wheel event.
    signal scrolled(int dx, int dy)
    // At most one step per wheel event, each `wheelNotch` units of vertical
    // travel: +1 up, -1 down.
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
            wheel.accepted = true;
            root.scrolled(wheel.angleDelta.x, wheel.angleDelta.y);
            if (!root.stepWheel)
                return;
            const dy = wheel.angleDelta.y;
            if (dy === 0)
                return;
            if (acc !== 0 && (dy > 0) !== (acc > 0))
                acc = 0;
            acc += dy;
            stale.restart();
            if (Math.abs(acc) >= root.wheelNotch) {
                const dir = acc > 0 ? 1 : -1;
                acc -= dir * root.wheelNotch;
                // A fast swipe gives one step per event, not a jump.
                acc = Math.max(-root.wheelNotch, Math.min(root.wheelNotch, acc));
                root.stepped(dir);
            }
        }
    }

    Timer {
        id: stale
        interval: Theme.wheelStaleMs
        onTriggered: area.acc = 0
    }
}
