import QtQuick
import qs.components
import qs.config

// One power menu item: a ListRow with the armed outline. The menu owns the
// selection and the armed id; the row only shows them.
ListRow {
    id: row

    // The Session action this row shows (id, label, command, confirm).
    required property var action
    // Keyboard selection (the menu's current row).
    property bool current: false
    // The action is armed: waiting for a second Enter or click.
    property bool armed: false
    // It was armed by a click, not by Enter: the hint says so.
    property bool armedByClick: false

    // Click on the row (the menu decides what that does).
    signal picked

    icon: Theme.powerIcons[row.action.id] ?? ""
    title: row.action.label
    subtitle: row.armed ? (row.armedByClick ? Theme.keyNav.confirmByClick : Theme.keyNav.confirmByKey) : ""
    selected: row.current
    onActivated: row.picked()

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
