import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.config
import qs.services

// Power menu, dropped from the centre of the bar. Lists Session.actions in
// order. Up/Down move the selection, Enter (or Space) runs it. Actions with
// `confirm` arm on the first Enter or click and run on the second one on
// the same row; moving to another row disarms. Esc disarms while armed and
// otherwise bubbles to the host, which closes the panel.
Item {
    id: root

    // Screen this surface is on (set by the host).
    required property ShellScreen screen
    // Most space the host can give this surface (px). If the content is
    // bigger, the host clips it: keep implicit size within these and scroll.
    required property int maxWidth
    required property int maxHeight

    // Index into Session.actions of the keyboard selection.
    property int current: 0
    // id of the confirm action waiting for a second Enter ("" = none).
    property string armedId: ""
    // The armed row was armed by a click (its hint then says "Click again").
    property bool armedByClick: false

    readonly property var actions: Session.actions
    readonly property int count: actions.length
    readonly property int pad: Theme.size.padding
    // One entry per action, with the row state the delegates show. The
    // delegates read only their entry (lint flags outer ids in delegates).
    readonly property var entries: root.actions.map((action, index) => ({
                action: action,
                index: index,
                current: index === root.current,
                armed: action.id === root.armedId,
                armedByClick: root.armedByClick,
                pick: root.pick
            }))

    implicitWidth: Theme.surface.powerMenuWidth
    implicitHeight: list.implicitHeight + 2 * root.pad

    // The key taker: the host gives the panel's Loader focus.
    focus: true
    Keys.onUpPressed: root.move(-1)
    Keys.onDownPressed: root.move(1)
    // Auto-repeat (a held key) never activates: holding Enter must not arm
    // and then run a confirm row. The key is still consumed.
    Keys.onReturnPressed: event => {
        if (!event.isAutoRepeat)
            root.activate(root.current, false);
        event.accepted = true;
    }
    Keys.onEnterPressed: event => {
        if (!event.isAutoRepeat)
            root.activate(root.current, false);
        event.accepted = true;
    }
    Keys.onSpacePressed: event => {
        if (!event.isAutoRepeat)
            root.activate(root.current, false);
        event.accepted = true;
    }

    // Content stays loaded through the close animation: forget the armed
    // row as soon as the panel starts closing.
    readonly property bool panelOpen: Panels.isOpen("power", root.screen)
    onPanelOpenChanged: {
        if (!root.panelOpen)
            root.armedId = "";
    }
    Keys.onEscapePressed: event => {
        // Accepted only when it disarmed something; otherwise the host closes.
        event.accepted = root.cancel();
    }

    function move(delta: int): void {
        const next = Math.max(0, Math.min(root.count - 1, root.current + delta));
        if (next !== root.current) {
            root.current = next;
            root.armedId = "";
        }
    }

    // Enter or click on row `index`: arm a confirm action, or run it.
    function activate(index: int, byClick: bool): void {
        if (index < 0 || index >= root.count)
            return;
        const action = root.actions[index];
        if (action.confirm && root.armedId !== action.id) {
            root.current = index;
            root.armedByClick = byClick;
            root.armedId = action.id;
            return;
        }
        root.armedId = "";
        Session.run(action.id);
        Panels.close();
    }

    // A click on a row moves the selection there first (disarming another
    // row), then acts on it.
    function pick(index: int): void {
        if (index !== root.current) {
            root.current = index;
            root.armedId = "";
        }
        root.activate(index, true);
    }

    // Esc: returns true when it disarmed a row.
    function cancel(): bool {
        if (root.armedId === "")
            return false;
        root.armedId = "";
        return true;
    }

    Column {
        id: list
        x: root.pad
        y: root.pad
        width: root.implicitWidth - 2 * root.pad
        spacing: Theme.size.spacing

        Text {
            text: "Power"
            color: Theme.muted
            font.family: Theme.font.ui
            font.pixelSize: Theme.font.label
            font.weight: Theme.font.semibold
            font.capitalization: Font.AllUppercase
        }

        Column {
            width: parent.width
            spacing: Theme.size.spacing / 2

            Repeater {
                id: rows
                model: root.entries

                delegate: PowerRow {
                    required property var modelData

                    width: parent.width
                    action: modelData.action
                    current: modelData.current
                    armed: modelData.armed
                    armedByClick: modelData.armedByClick
                    onPicked: modelData.pick(modelData.index)
                }
            }
        }
    }

    // Dev only (QS_DEBUG=1): drive the keys and read the selection, for
    // tests. Exists while the panel is open.
    IpcHandler {
        enabled: Quickshell.env("QS_DEBUG") === "1"
        target: "svc-power"

        function state(): string {
            return JSON.stringify({
                current: root.current,
                currentId: root.count > 0 ? root.actions[root.current].id : "",
                armed: root.armedId,
                armedByClick: root.armedByClick
            });
        }

        // Like a click on row `index` (arms a confirm row "by click").
        function click(index: int): string {
            root.pick(index);
            return "ok";
        }

        // name: up | down | enter | space | esc
        function key(name: string): string {
            if (name === "up")
                root.move(-1);
            else if (name === "down")
                root.move(1);
            else if (name === "enter" || name === "space")
                root.activate(root.current, false);
            else if (name === "esc")
                return root.cancel() ? "disarmed" : "bubble";
            return "ok";
        }
    }
}
