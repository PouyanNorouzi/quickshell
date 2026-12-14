pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.services

// Menu of a tray item as an attached popout. The SystemTrayItem is
// Panels.payload. Submenus drill in with a back row.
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
    }

    function valuesOf(model: var): var {
        return model.values;
    }
    readonly property var entries: valuesOf(opener.children)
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
                    anchors.fill: parent
                    text: root.path.length > 0 ? root.path[root.path.length - 1].text : ""
                    glyph: Theme.icons.chevronLeft
                    onActivated: root.path = root.path.slice(0, -1)
                }
            }
            Repeater {
                model: opener.children

                Item {
                    id: item

                    required property var modelData
                    required property int index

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
                        visible: !item.modelData.isSeparator
                        anchors.fill: parent
                        enabled: item.modelData.enabled
                        text: item.modelData.text
                        iconSource: item.modelData.icon
                        mark: item.modelData.buttonType === QsMenuButtonType.RadioButton ? (item.modelData.checkState === Qt.Checked ? Theme.popout.radioOn : Theme.popout.radioOff) : item.modelData.buttonType === QsMenuButtonType.CheckBox ? (item.modelData.checkState === Qt.Checked ? Theme.popout.checkOn : Theme.popout.checkOff) : ""
                        glyph: item.modelData.hasChildren ? Theme.icons.chevronRight : ""
                        onActivated: {
                            if (item.modelData.hasChildren) {
                                root.path = root.path.concat([item.modelData]);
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
}
