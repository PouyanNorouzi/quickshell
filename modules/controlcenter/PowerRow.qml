import QtQuick
import qs.components
import qs.config

// One row of the power page: a ListRow with the armed outline. The page owns
// the armed id; the control center's KeyNav sets `selected`. A click and
// Enter both end in `picked`, which says which one it was (the armed hint
// differs).
Item {
    id: row

    // The Session action this row shows (id, label, command, confirm).
    required property var action
    // Keyboard selection (KeyNav): 2 px text outline.
    property bool selected: false
    // The action is armed: waiting for a second Enter or click.
    property bool armed: false
    // It was armed by a click, not by Enter: the hint says so.
    property bool armedByClick: false
    // For KeyNav's state (dev IPC).
    readonly property string title: row.action.label

    // Click (byClick) or Enter/Space; the page decides what that does.
    signal picked(bool byClick)

    // Enter/Space while selected (KeyNav).
    function keyActivate(): void {
        row.picked(false);
    }

    implicitHeight: Theme.controlSize.rowHeight

    ListRow {
        anchors.fill: parent
        icon: Theme.powerIcons[row.action.id] ?? ""
        title: row.action.label
        subtitle: row.armed ? (row.armedByClick ? Theme.keyNav.confirmByClick : Theme.keyNav.confirmByKey) : ""
        selected: row.selected
        onActivated: row.picked(true)
    }

    // Armed: an alert outline over the selection outline.
    Rectangle {
        anchors.fill: parent
        radius: Theme.cardRadius
        color: Theme.transparent
        border.width: Theme.size.selectionOutline
        border.color: Theme.alert
        visible: row.armed
    }
}
