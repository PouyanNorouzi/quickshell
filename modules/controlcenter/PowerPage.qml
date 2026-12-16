pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import qs.components

// The power page of the control center (design: Power page). It replaces the
// control center's content in place: a header (‹ back, "Power") and one row
// per Session action, in order. Lock, Log out and Suspend run on one click or
// Enter; actions with `confirm` (Reboot, Shut down) arm on the first and run
// on the second on the same row. Moving the selection or Esc disarms.
// Running an action closes the panel.
//
// Keys come through the control center's KeyNav (see navItems): ↑/↓ and Tab
// move over the back button and the rows, Enter/Space runs (auto-repeat is
// ignored there). The control center asks `cancel()` on Esc.
Item {
    id: root

    // The control center is open here (false from the start of its close
    // animation): an armed row is forgotten then.
    property bool live: false
    // The control center swallows clicks right after a page swap (dev IPC
    // state shows it).
    property bool clickGuard: false

    // The back button was used (the control center swaps back).
    signal backRequested
    // A row was clicked: the control center moves a keyboard selection there.
    signal selectRequested(Item item)
    // Dev IPC (svc-power key): a key for the control center to handle.
    signal keyFed(int key)

    readonly property int pad: Theme.controlCenter.padding
    readonly property var actions: Session.actions

    // id of the confirm action waiting for a second Enter or click ("" = none).
    property string armedId: ""
    // The armed row was armed by a click (its hint then says "Click again").
    property bool armedByClick: false

    // The selectable items in reading order: back, then the rows.
    function navItems(): var {
        const items = [backButton];
        for (let i = 0; i < rowRep.count; i++)
            items.push(rowRep.itemAt(i));
        return items;
    }
    // Where a keyboard open starts: the first row (Lock).
    readonly property Item firstRow: rowRep.count > 0 ? rowRep.itemAt(0) : null

    // Enter or click on row `index`: arm a confirm action, or run it.
    function activate(index: int, byClick: bool): void {
        if (index < 0 || index >= root.actions.length)
            return;
        const action = root.actions[index];
        if (action.confirm && root.armedId !== action.id) {
            root.armedByClick = byClick;
            root.armedId = action.id;
            return;
        }
        root.armedId = "";
        Session.run(action.id);
        Panels.close();
    }

    // A click on a row: the selection moves there first (which disarms
    // another row), then it acts.
    function pick(index: int): void {
        const item = rowRep.itemAt(index);
        if (!item)
            return;
        root.selectRequested(item);
        root.activate(index, true);
    }

    // Esc: returns true when it disarmed a row (then the panel stays open).
    function cancel(): bool {
        if (root.armedId === "")
            return false;
        root.armedId = "";
        return true;
    }

    // Index of the selected row, -1 for none (or the back button).
    function selectedIndex(): int {
        for (let i = 0; i < rowRep.count; i++) {
            if ((rowRep.itemAt(i) as PowerRow)?.selected)
                return i;
        }
        return -1;
    }

    onLiveChanged: {
        if (!root.live)
            root.armedId = "";
    }

    implicitHeight: root.pad + Theme.controlSize.iconButton + Theme.controlCenter.sectionGap + rows.implicitHeight + root.pad

    RowLayout {
        id: header
        x: root.pad
        y: root.pad
        width: root.width - 2 * root.pad
        height: Theme.controlSize.iconButton
        spacing: Theme.size.spacing

        IconButton {
            id: backButton
            icon: Theme.icons.chevronLeft
            tooltip: "Back to the control center"
            onClicked: root.backRequested()
            onSelectedChanged: root.armedId = ""
        }
        Text {
            Layout.fillWidth: true
            text: "Power"
            color: Theme.text
            font.family: Theme.font.ui
            font.weight: Theme.font.semibold
            font.pixelSize: Theme.font.body
        }
    }

    Column {
        id: rows
        x: root.pad
        y: header.y + header.height + Theme.controlCenter.sectionGap
        width: root.width - 2 * root.pad
        spacing: Theme.size.spacing / 2

        Repeater {
            id: rowRep
            model: root.actions

            delegate: PowerRow {
                required property var modelData
                required property int index

                width: rows.width
                action: modelData
                armed: modelData.id === root.armedId
                armedByClick: root.armedByClick
                // Moving the selection (to or from any row) disarms.
                onSelectedChanged: root.armedId = ""
                onPicked: byClick => byClick ? root.pick(index) : root.activate(index, false)
            }
        }
    }

    // Dev only (QS_DEBUG=1): drive the page and read its state, for tests.
    // Exists while the page is shown in an open control center.
    IpcHandler {
        enabled: Quickshell.env("QS_DEBUG") === "1" && root.live
        target: "svc-power"

        function state(): string {
            const i = root.selectedIndex();
            return JSON.stringify({
                current: i,
                currentId: i >= 0 ? root.actions[i].id : "",
                armed: root.armedId,
                armedByClick: root.armedByClick,
                clickGuard: root.clickGuard
            });
        }

        // Like a click on row `index` (arms a confirm row "by click").
        function click(index: int): string {
            root.pick(index);
            return "ok";
        }

        // name: up | down | enter | space | esc. Esc only disarms here
        // ("disarmed"); otherwise it says "bubble" (a real Esc would close).
        function key(name: string): string {
            if (name === "esc")
                return root.cancel() ? "disarmed" : "bubble";
            const keys = {
                up: Qt.Key_Up,
                down: Qt.Key_Down,
                enter: Qt.Key_Return,
                space: Qt.Key_Space
            };
            if (keys[name] === undefined)
                return "unknown key";
            root.keyFed(keys[name]);
            return "ok";
        }
    }
}
