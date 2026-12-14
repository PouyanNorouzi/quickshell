pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.components

// Menu of a tray item as an attached popout. The SystemTrayItem is
// Panels.payload. Submenus drill in with a back row.
// Keys: ↑/↓/Tab select an entry, Enter/Space runs it (or opens its
// submenu), → opens a submenu, ← or Backspace goes back one level. After a
// keyboard drill-in the first entry is selected; going back selects the
// submenu entry it came from.
Item {
    id: root

    // Screen this surface is on (set by the host).
    required property ShellScreen screen
    // Most space the host can give this surface (px). Longer content scrolls.
    required property int maxWidth
    required property int maxHeight

    // The tray item whose menu is shown.
    readonly property var trayItem: Panels.payload
    // Open submenu entries, outermost first; empty = the root menu.
    property var path: []
    readonly property var current: path.length > 0 ? path[path.length - 1] : (trayItem ? trayItem.menu : null)

    implicitWidth: Math.min(Theme.popout.menuWidth, maxWidth)
    implicitHeight: Math.min(flick.contentHeight + Theme.size.spacing * 2, maxHeight)

    onTrayItemChanged: {
        if (path.length > 0)
            path = [];
        pathKeys = [];
    }

    // Set by a keyboard drill-in / back: select an entry once the new rows
    // exist (the entry equal to `selectKey`, else the first).
    property bool selectPending: false
    property var selectKey: null

    // navKey of the entry each open submenu came from (the entry objects
    // are new when the parent menu reloads, so match index and text).
    property var pathKeys: []

    function openSubmenu(entry: var, key: string, byKey: bool): void {
        root.prepareSelect(byKey, null);
        root.pathKeys = root.pathKeys.concat([key]);
        root.path = root.path.concat([entry]);
    }
    function back(byKey: bool): void {
        if (root.path.length === 0)
            return;
        root.prepareSelect(byKey, root.pathKeys[root.pathKeys.length - 1] ?? null);
        root.pathKeys = root.pathKeys.slice(0, -1);
        root.path = root.path.slice(0, -1);
    }
    function prepareSelect(byKey: bool, key: var): void {
        root.selectPending = byKey;
        root.selectKey = key;
        nav.select(null);
        nav.later(root.trySelect);
    }
    function trySelect(): void {
        if (!root.selectPending)
            return;
        const list = nav.items();
        // Going back: the entry we came from. Drilling in: the first entry;
        // the back row only until the entries have loaded.
        const found = root.selectKey !== null ? list.find(i => nav.dyn(i).navKey === root.selectKey) : list.find(i => i !== backRow);
        nav.select(found ?? list[0] ?? null);
        if (found)
            root.selectPending = false;
    }

    // Held keys never drill in or out (one level per press).
    function onKey(key: int, modifiers: int, autoRepeat: bool): bool {
        if ((key === Qt.Key_Left || key === Qt.Key_Backspace) && root.path.length > 0) {
            if (!autoRepeat)
                root.back(true);
            return true;
        }
        const sel = nav.dyn(nav.current);
        if (key === Qt.Key_Right && sel && sel.hasSubmenu && nav.usable(nav.current)) {
            if (!autoRepeat)
                sel.keyActivate();
            return true;
        }
        const used = nav.handle(key, modifiers, autoRepeat);
        // The user picked an entry while the rows were still loading: that
        // choice wins over the pending one (the back row doesn't count).
        if (nav.current && nav.current !== backRow)
            root.selectPending = false;
        return used;
    }

    focus: true
    Keys.onPressed: event => {
        event.accepted = root.onKey(event.key, event.modifiers, event.isAutoRepeat);
    }

    KeyNav {
        id: nav
        flick: flick
        live: Panels.isOpen("tray", root.screen)
        collect: () => {
            const items = [backRow];
            for (let i = 0; i < rows.count; i++)
                items.push((rows.itemAt(i) as TrayEntry)?.row ?? null);
            return items;
        }
        onKeyFed: (key, modifiers) => root.onKey(key, modifiers, false)
    }

    function valuesOf(model: var): var {
        return model.values;
    }
    readonly property var entries: valuesOf(opener.children)
    // Any entry of this level has a drawable icon: all rows reserve the slot.
    readonly property bool anyIcon: entries.some(e => !e.isSeparator && MenuIcons.resolve(e.icon) !== "")
    // A separator is dropped when leading, trailing or doubled.
    function sepHidden(i: int): bool {
        const e = entries;
        if (i < 0 || i >= e.length || !e[i].isSeparator)
            return false;
        if (i > 0 && e[i - 1].isSeparator)
            return true;
        let before = false, after = false;
        for (let k = 0; k < i; k++)
            before = before || !e[k].isSeparator;
        for (let k = i + 1; k < e.length; k++)
            after = after || !e[k].isSeparator;
        return !before || !after;
    }

    QsMenuOpener {
        id: opener
        menu: root.current
    }

    Flickable {
        id: flick
        anchors.fill: parent
        anchors.margins: Theme.size.spacing
        contentWidth: width
        contentHeight: col.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: col
            width: flick.width

            // Back row while inside a submenu.
            Item {
                visible: root.path.length > 0
                width: col.width
                height: visible ? Theme.popout.menuRowHeight : 0

                MenuRow {
                    id: backRow
                    anchors.fill: parent
                    text: root.path.length > 0 ? root.path[root.path.length - 1].text : ""
                    glyph: Theme.icons.chevronLeft
                    onActivated: root.back(nav.current === backRow)
                }
            }
            Repeater {
                id: rows
                model: opener.children
                onItemAdded: nav.later(root.trySelect)

                TrayEntry {
                    id: item

                    required property var modelData
                    required property int index
                    row: entryRow

                    width: col.width
                    visible: !root.sepHidden(index)
                    height: !visible ? 0 : modelData.isSeparator ? Theme.popout.separatorHeight : Theme.popout.menuRowHeight

                    Rectangle {
                        visible: item.modelData.isSeparator
                        anchors.verticalCenter: parent.verticalCenter
                        x: Theme.size.padding
                        width: parent.width - Theme.size.padding * 2
                        height: Theme.hairline
                        color: Theme.separator
                    }
                    MenuRow {
                        id: entryRow
                        // The menu entry, to select it again after going back.
                        readonly property string navKey: item.index + ":" + item.modelData.text
                        visible: !item.modelData.isSeparator
                        anchors.fill: parent
                        enabled: item.modelData.enabled
                        text: item.modelData.text
                        iconSource: item.modelData.icon
                        reserveIcon: root.anyIcon
                        mark: item.modelData.buttonType === QsMenuButtonType.RadioButton ? (item.modelData.checkState === Qt.Checked ? Theme.popout.radioOn : Theme.popout.radioOff) : item.modelData.buttonType === QsMenuButtonType.CheckBox ? (item.modelData.checkState === Qt.Checked ? Theme.popout.checkOn : Theme.popout.checkOff) : ""
                        glyph: item.modelData.hasChildren ? Theme.icons.chevronRight : ""
                        hasSubmenu: item.modelData.hasChildren
                        onActivated: {
                            if (item.modelData.hasChildren) {
                                root.openSubmenu(item.modelData, entryRow.navKey, nav.current === entryRow);
                            } else {
                                item.modelData.triggered();
                                Panels.close();
                            }
                        }
                    }
                }
            }
        }
    }

    // One menu entry: a separator or a row.
    component TrayEntry: Item {
        property Item row: null
    }
}
