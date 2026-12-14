pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.components

// Wi-Fi list popout under the network icon (reads Network): radio switch,
// visible networks (connected first, then by strength), an inline password
// field under a secured, unknown network. Scans while open.
// Keys: ↑/↓/Tab select the radio switch or a network, Enter/Space toggles
// Wi-Fi or connects (opens the password field for a new secured network).
// The field takes the keys while open: Enter connects, Esc closes the field
// and gives the keys back to the list.
Item {
    id: root

    // Screen this surface is on (set by the host).
    required property ShellScreen screen
    // Most space the host can give this surface (px). Longer content scrolls.
    required property int maxWidth
    required property int maxHeight

    // True while a password field is shown: the panel needs typing.
    property bool needsKeyboard: pendingName !== ""

    // Name of the network whose password field is shown ("" = none).
    property string pendingName: ""
    // Networks in display order, re-sorted when networks come and go (not
    // on every strength tick, so rows and the password field stay put).
    property var ordered: []

    implicitWidth: Math.min(Theme.surface.popoutWidth, maxWidth)
    implicitHeight: Math.min((head.visible ? head.height : 0) + (list.count > 0 ? list.contentHeight : empty.implicitHeight) + Theme.size.padding * 2 + Theme.size.spacing, maxHeight)

    // Order changed while a password field was open: apply it afterwards.
    property bool stale: false
    onPendingNameChanged: {
        if (pendingName === "" && stale)
            resort();
        // The field is gone: the list takes the keys again.
        if (pendingName === "")
            root.forceActiveFocus();
    }

    // While the password field is open nothing reaches the list: keys the
    // field doesn't use (Enter after submitting, ↑/↓, Tab) stop here. Esc is
    // the field's own; if it gets here anyway it closes the field.
    function onKey(key: int, modifiers: int, autoRepeat: bool): bool {
        if (root.pendingName !== "") {
            if (key === Qt.Key_Escape)
                root.pendingName = "";
            return true;
        }
        return nav.handle(key, modifiers, autoRepeat);
    }

    focus: true
    Keys.onPressed: event => {
        event.accepted = root.onKey(event.key, event.modifiers, event.isAutoRepeat);
    }

    KeyNav {
        id: nav
        flick: list
        live: Panels.isOpen("wifi", root.screen)
        collect: () => {
            const items = [radio];
            for (let i = 0; i < rows.count; i++)
                items.push((rows.itemAt(i) as WifiEntry)?.row ?? null);
            return items;
        }
        onKeyFed: (key, modifiers) => root.onKey(key, modifiers, false)
    }

    function resort(): void {
        // Keep rows (and the typed password) while the field is open.
        if (pendingName !== "") {
            stale = true;
            return;
        }
        stale = false;
        const l = Network.networks.slice();
        l.sort((a, b) => (b.connected ? 1 : 0) - (a.connected ? 1 : 0) || b.strength - a.strength);
        ordered = l;
    }
    function strengthGlyph(s: int): string {
        const levels = Theme.icons.wifiStrength;
        return levels[Math.max(0, Math.min(levels.length - 1, Math.round(s / 25)))];
    }
    function subtitleOf(e): string {
        const parts = [];
        if (e.connected)
            parts.push("Connected");
        else if (e.known)
            parts.push("Saved");
        if (e.secured)
            parts.push("Secured");
        return parts.join(" · ");
    }
    function choose(e): void {
        if (e.connected) {
            Network.disconnectWifi();
        } else if (e.known || !e.secured) {
            Network.connectTo(e, "");
            Panels.close();
        } else {
            pendingName = pendingName === e.name ? "" : e.name;
        }
    }

    Component.onCompleted: {
        resort();
        Network.scan();
    }
    Component.onDestruction: Network.stopScan()

    Connections {
        target: Network
        function onNetworksChanged(): void {
            root.resort();
        }
    }

    Row {
        id: head
        visible: Network.hasWifi
        x: Theme.size.padding
        y: Theme.size.padding
        width: parent.width - Theme.size.padding * 2
        height: Theme.controlSize.iconButton
        spacing: Theme.size.spacing

        SectionLabel {
            anchors.verticalCenter: parent.verticalCenter
            text: "Wi-Fi"
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: Network.wifiEnabled && Network.scanning
            text: "Scanning"
            color: Theme.muted
            font.family: Theme.font.ui
            font.pixelSize: Theme.font.secondary
        }
    }
    IconButton {
        id: radio
        visible: Network.hasWifi
        anchors.top: head.top
        anchors.right: head.right
        icon: Network.wifiEnabled ? Theme.popout.wifi : Theme.icons.wifiOff
        checked: Network.wifiEnabled
        tooltip: "Wi-Fi"
        onClicked: Network.toggleWifi()
    }

    Flickable {
        id: list
        readonly property int count: rows.count
        anchors.top: head.bottom
        anchors.topMargin: Theme.size.spacing
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Theme.size.padding
        anchors.rightMargin: Theme.size.padding
        height: Math.min(contentHeight, root.maxHeight - head.height - Theme.size.padding * 2 - Theme.size.spacing)
        contentWidth: width
        contentHeight: rowsCol.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: rowsCol
            width: list.width
            spacing: Theme.size.spacing

            Repeater {
                id: rows
                model: Network.hasWifi && Network.wifiEnabled ? root.ordered : []

                delegate: WifiEntry {
                    id: del

                    required property var modelData
                    readonly property bool asking: root.pendingName === modelData.name
                    row: netRow

                    width: rowsCol.width
                    spacing: Theme.size.spacing / 2

                    ListRow {
                        id: netRow
                        // Finds the row again after a re-sort (KeyNav).
                        readonly property string navKey: del.modelData.name
                        width: del.width
                        icon: root.strengthGlyph(del.modelData.strength)
                        title: del.modelData.name
                        subtitle: root.subtitleOf(del.modelData)
                        trailing: del.modelData.secured ? Theme.icons.lock : ""
                        highlighted: del.modelData.connected
                        onActivated: root.choose(del.modelData)
                    }
                    Rectangle {
                        visible: del.asking
                        width: del.width
                        height: Theme.popout.fieldHeight
                        radius: Theme.cardRadius
                        color: Theme.panel
                        border.width: Theme.hairline
                        border.color: Theme.outline

                        Text {
                            visible: field.text === ""
                            anchors.verticalCenter: parent.verticalCenter
                            x: Theme.size.padding
                            text: "Password"
                            color: Theme.muted
                            font.family: Theme.font.ui
                            font.pixelSize: Theme.font.body
                        }
                        TextInput {
                            id: field
                            anchors.fill: parent
                            anchors.leftMargin: Theme.size.padding
                            anchors.rightMargin: Theme.size.padding
                            verticalAlignment: TextInput.AlignVCenter
                            echoMode: TextInput.Password
                            color: Theme.text
                            font.family: Theme.font.mono
                            font.pixelSize: Theme.font.body
                            clip: true
                            focus: del.asking
                            onVisibleChanged: if (visible)
                                forceActiveFocus()
                            Keys.onEscapePressed: event => {
                                event.accepted = true;
                                root.pendingName = "";
                            }
                            onAccepted: {
                                if (text === "")
                                    return;
                                Network.connectTo(del.modelData, text);
                                root.pendingName = "";
                                Panels.close();
                            }
                        }
                    }
                }
            }
        }
    }

    // Empty states.
    Text {
        id: empty
        visible: list.count === 0
        anchors.top: head.visible ? head.bottom : parent.top
        anchors.topMargin: head.visible ? Theme.size.spacing : Theme.size.padding
        x: Theme.size.padding
        text: !Network.hasWifi ? "No Wi-Fi device" : !Network.wifiEnabled ? "Wi-Fi is off" : Network.scanning ? "Looking for networks" : "No networks found"
        color: Theme.muted
        font.family: Theme.font.ui
        font.pixelSize: Theme.font.secondary
    }

    // One network: its row and, under it, the password field.
    component WifiEntry: Column {
        property Item row: null
    }
}
