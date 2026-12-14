import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.components

// App launcher rising from the bottom edge: search field at the bottom,
// results stacked above it (best match right above the field). Reads Apps.
Item {
    id: launcher

    // Screen this surface is on (set by the host).
    required property ShellScreen screen
    // Most space the host can give this surface (px).
    required property int maxWidth
    required property int maxHeight

    // The launcher always needs typing.
    readonly property bool needsKeyboard: true

    property string query: ""
    // Index (best first) of the current result, and of the first one shown.
    property int current: 0
    property int offset: 0

    readonly property var results: Apps.search(launcher.query)
    readonly property int rowStep: Theme.launcher.rowHeight + Theme.launcher.gap
    readonly property int fixedHeight: Theme.launcher.paddingTop + Theme.launcher.fieldHeight + Theme.launcher.paddingBottom
    // Rows that fit in maxHeight, capped by the token.
    readonly property int fitRows: Math.max(1, Math.floor((launcher.maxHeight - launcher.fixedHeight) / launcher.rowStep))
    readonly property int rowCount: Math.min(Theme.launcher.maxResults, launcher.fitRows, Math.max(1, launcher.results.length))
    // Shown entries, farthest first (the column is top to bottom). Only
    // reassigned when the visible entries change, so moving the selection
    // keeps the rows (and their icons).
    property var shown: []

    function refreshShown(): void {
        const next = launcher.results.slice(launcher.offset, launcher.offset + launcher.rowCount).reverse();
        if (next.length === launcher.shown.length && next.every((e, i) => e === launcher.shown[i]))
            return;
        launcher.shown = next;
    }
    onResultsChanged: {
        launcher.select(launcher.current);
        launcher.refreshShown();
    }
    onOffsetChanged: launcher.refreshShown()

    implicitWidth: Theme.size.launcherWidth
    implicitHeight: launcher.fixedHeight + launcher.rowCount * launcher.rowStep

    function select(i: int): void {
        launcher.current = Math.max(0, Math.min(launcher.results.length - 1, i));
        if (launcher.current < launcher.offset)
            launcher.offset = launcher.current;
        else if (launcher.current >= launcher.offset + launcher.rowCount)
            launcher.offset = launcher.current - launcher.rowCount + 1;
    }

    function launchCurrent(): void {
        const e = launcher.results[launcher.current];
        if (!e)
            return;
        Apps.launch(e);
        Panels.close();
    }

    onQueryChanged: {
        launcher.current = 0;
        launcher.offset = 0;
    }
    onRowCountChanged: {
        launcher.select(launcher.current);
        launcher.refreshShown();
    }

    Component.onCompleted: {
        launcher.refreshShown();
        if (Panels.debugEnabled) {
            const q = Quickshell.env("QS_LAUNCHER_QUERY");
            if (q)
                input.text = q;
            console.log("launcher: ready at " + Date.now() + " results=" + launcher.results.length);
        }
    }

    Column {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.topMargin: Theme.launcher.paddingTop
        anchors.leftMargin: Theme.launcher.paddingSide
        anchors.rightMargin: Theme.launcher.paddingSide
        spacing: Theme.launcher.gap

        Text {
            visible: launcher.results.length === 0
            width: parent.width
            height: Theme.launcher.rowHeight
            verticalAlignment: Text.AlignVCenter
            leftPadding: Theme.size.padding
            text: Theme.launcher.noResults
            color: Theme.muted
            font.family: Theme.font.ui
            font.pixelSize: Theme.font.body
        }
        Repeater {
            id: rep
            model: launcher.shown
            readonly property int current: launcher.current
            readonly property var all: launcher.results

            ListRow {
                id: row
                required property var modelData
                required property int index
                // qmllint disable unqualified
                readonly property bool isCurrent: rep.all.indexOf(row.modelData) === rep.current
                // qmllint enable unqualified
                width: parent.width
                height: Theme.launcher.rowHeight
                highlighted: row.isCurrent
                image: Quickshell.iconPath(row.modelData.icon, Theme.launcher.fallbackIcon)
                title: row.modelData.name
                trailing: row.modelData.genericName
                onActivated: {
                    Apps.launch(row.modelData);
                    Panels.close();
                }
            }
        }
        Rectangle {
            width: parent.width
            height: Theme.launcher.fieldHeight
            radius: Theme.launcher.fieldRadius
            color: Theme.hover

            Text {
                id: glyph
                anchors.left: parent.left
                anchors.leftMargin: Theme.launcher.fieldPadding
                anchors.verticalCenter: parent.verticalCenter
                text: Theme.icons.search
                color: Theme.muted
                font.family: Theme.font.icon
                font.pixelSize: Theme.font.iconSize
            }
            TextInput {
                id: input
                anchors.left: glyph.right
                anchors.leftMargin: Theme.launcher.fieldGap
                anchors.right: parent.right
                anchors.rightMargin: Theme.launcher.fieldPadding
                anchors.verticalCenter: parent.verticalCenter
                focus: true
                clip: true
                color: Theme.text
                selectionColor: Theme.accent
                selectedTextColor: Theme.textOnAccent
                font.family: Theme.font.ui
                font.pixelSize: Theme.launcher.fieldFontSize
                onTextChanged: launcher.query = text
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Up) {
                        launcher.select(launcher.current + 1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Down) {
                        launcher.select(launcher.current - 1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        if (!event.isAutoRepeat)
                            launcher.launchCurrent();
                        event.accepted = true;
                    }
                }

                Text {
                    visible: input.text === ""
                    anchors.verticalCenter: parent.verticalCenter
                    text: Theme.launcher.placeholder
                    color: Theme.muted
                    font: input.font
                }
            }
        }
    }
}
