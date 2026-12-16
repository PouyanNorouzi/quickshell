pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.config
import qs.services
import qs.components
import qs.modules.popouts

// The Network page of the control center (design: Control center, Network
// page). It replaces the control center's content in place: a header (back,
// title, the Wi-Fi on/off button while a Wi-Fi device exists), the Ethernet
// section (wired devices with a cable), the Wi-Fi section, and a "More
// network settings" row. Reads and drives the Network service only. Scans
// for Wi-Fi networks while it exists.
//
// Ethernet rows act only through their Connect / Disconnect button (a click
// on the row does nothing; Enter/Space on a selected row runs the button).
// Wi-Fi rows act on a click: disconnect, connect, or open the password field
// under a new secured network. While the field is open the page takes the
// keyboard (`needsKeyboard`) and the rows keep their order.
//
// Keys (through the control center's KeyNav, see navItems): Enter/Space runs
// the selected row's action, Delete forgets a saved Wi-Fi network.
Item {
    id: root

    // The back button was used (the control center swaps back).
    signal backRequested
    // The password field closed: the control center takes the keys again.
    signal keysReturned

    // The control center's KeyNav is live, and its click guard runs (dev
    // IPC below).
    property bool live: false
    property bool clickGuard: false

    readonly property int pad: Theme.controlCenter.padding
    // The scrolling part, for KeyNav.
    readonly property Flickable flick: scroller

    // Name of the network whose password field is shown ("" = none).
    property string pendingName: ""
    // True while the password field is shown: the panel needs typing.
    readonly property bool needsKeyboard: pendingName !== ""
    // The shown password field (dev IPC).
    property TextInput activeField: null
    // What is typed in the field; survives a rebuild of the rows.
    property string typed: ""

    // Wi-Fi entries in display order: connected first, then by strength.
    // Re-sorted when networks come and go or one (dis)connects, not on
    // strength ticks, and never while the password field is open.
    property var ordered: []
    property bool stale: false
    readonly property string orderKey: Network.networks.map(e => e.name + (e.connected ? "+" : "-")).join("\n")
    onOrderKeyChanged: resort()
    // The service replaced the array (entries came or went, maybe with the
    // same names): re-sort too, so `ordered` never keeps a destroyed entry.
    Connections {
        target: Network
        function onNetworksChanged(): void {
            root.resort();
        }
    }

    // Nothing to list: no wired device with a cable and no Wi-Fi device.
    readonly property bool nothing: Network.wiredEntries.length === 0 && !Network.hasWifi

    // The selectable items in reading order: back, the Wi-Fi button, the
    // Ethernet rows, the Wi-Fi rows, the settings row.
    function navItems(): var {
        const items = [backButton, wifiButton];
        for (let i = 0; i < wiredRep.count; i++)
            items.push(wiredRep.itemAt(i));
        for (let i = 0; i < wifiRep.count; i++)
            items.push(root.rowOf(wifiRep.itemAt(i)));
        items.push(settingsRow);
        return items;
    }
    // The ListRow of a Wi-Fi delegate (untyped: `row` is the delegate's own).
    function rowOf(item: var): var {
        return item ? item.row : null;
    }

    function resort(): void {
        const list = Network.networks;
        if (root.pendingName !== "") {
            // The network of the open field went away: close the field.
            if (!list.some(e => e.name === root.pendingName)) {
                root.closeField();
                return;
            }
            // Keep the order (and the field) while it is open: drop only
            // the networks that went away (their entries are destroyed),
            // and apply the rest when the field closes.
            root.stale = true;
            if (root.ordered.some(e => !list.includes(e)))
                root.ordered = root.ordered.filter(e => list.includes(e));
            return;
        }
        root.stale = false;
        const l = list.slice();
        l.sort((a, b) => (b.connected ? 1 : 0) - (a.connected ? 1 : 0) || b.strength - a.strength);
        root.ordered = l;
    }
    function strengthGlyph(s: int): string {
        const levels = Theme.icons.wifiStrength;
        return levels[Math.max(0, Math.min(levels.length - 1, Math.round(s / 25)))];
    }
    // A Wi-Fi row's click or Enter: a new secured network opens (or closes)
    // its password field; anything else goes to the service.
    function choose(e: var): void {
        if (e.busy)
            return;
        if (e.needsPassword) {
            const next = root.pendingName === e.name ? "" : e.name;
            root.typed = "";
            root.pendingName = next;
            return;
        }
        root.pendingName = "";
        Network.activate(e, "");
    }
    function closeField(): void {
        root.typed = "";
        root.pendingName = "";
    }
    // A key while the password field is open (the control center asks
    // first): Esc closes the field, nothing else reaches the page.
    function fieldKey(key: int): bool {
        if (key === Qt.Key_Escape)
            root.closeField();
        return true;
    }

    onPendingNameChanged: {
        if (pendingName === "") {
            if (stale)
                resort();
            root.keysReturned();
        }
    }

    // Top of the scrolling part: under the header.
    readonly property real scrollTop: root.pad + Theme.controlSize.iconButton + Theme.controlCenter.sectionGap

    implicitHeight: root.scrollTop + body.implicitHeight + root.pad

    Component.onCompleted: {
        resort();
        Network.scan();
    }
    Component.onDestruction: Network.stopScan()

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
        }
        Text {
            Layout.fillWidth: true
            text: "Network"
            color: Theme.text
            font.family: Theme.font.ui
            font.weight: Theme.font.semibold
            font.pixelSize: Theme.font.body
        }
        IconButton {
            id: wifiButton
            visible: Network.hasWifi
            // A hardware switch has Wi-Fi off: nothing to do from here.
            enabled: !Network.wifiHardwareOff
            icon: Network.wifiEnabled ? Theme.popout.wifi : Theme.icons.wifiOff
            checked: Network.wifiEnabled
            tooltip: Network.wifiEnabled ? "Turn Wi-Fi off" : "Turn Wi-Fi on"
            onClicked: Network.toggleWifi()
        }
    }

    Flickable {
        id: scroller
        y: root.scrollTop
        width: root.width
        height: root.height - root.scrollTop
        clip: true
        contentWidth: width
        contentHeight: body.implicitHeight + root.pad
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height

        Column {
            id: body
            x: root.pad
            width: root.width - 2 * root.pad
            spacing: Theme.controlCenter.sectionGap

            // Ethernet: wired devices with a cable plugged in.
            DeviceSection {
                id: wiredSection
                rowRep: wiredRep
                visible: Network.wiredEntries.length > 0
                width: body.width
                spacing: Theme.size.spacing

                SectionLabel {
                    text: "Ethernet"
                }

                Repeater {
                    id: wiredRep
                    model: Network.wiredEntries

                    // The KeyNav item is this wrapper, not the ListRow: a
                    // click on the row does nothing, Enter/Space runs the
                    // button.
                    delegate: Item {
                        id: wired

                        required property var modelData
                        // Finds the row again after the list rebuilds (KeyNav).
                        readonly property string navKey: modelData.device.name
                        // For KeyNav's state (dev IPC).
                        readonly property string title: modelData.name
                        // Keyboard selection (KeyNav).
                        property bool selected: false
                        readonly property bool canAct: !modelData.busy && (modelData.connected || modelData.hasProfile)
                        readonly property bool showActions: (wiredRow.hovered || selected) && canAct

                        // Enter/Space while selected: the button's action.
                        function keyActivate(): void {
                            if (wired.canAct)
                                Network.activateWired(wired.modelData);
                        }

                        width: wiredSection.width
                        implicitHeight: Theme.controlSize.rowHeight

                        ListRow {
                            id: wiredRow
                            anchors.fill: parent
                            icon: Theme.icons.wired
                            title: wired.modelData.name
                            subtitle: wired.modelData.status
                            subtitleWarning: wired.modelData.failed && !highlighted
                            selected: wired.selected
                            highlighted: wired.modelData.connected
                            // A failure text is long: it gets the room while no button shows.
                            extrasWidth: wired.modelData.failed && !wired.showActions ? 0 : Theme.btRowActionsWidth

                            extras: [
                                PillButton {
                                    visible: wired.showActions
                                    text: wired.modelData.connected ? "Disconnect" : "Connect"
                                    accentRow: wiredRow.highlighted
                                    onClicked: Network.activateWired(wired.modelData)
                                },
                                Spinner {
                                    visible: wired.modelData.busy
                                    Layout.preferredWidth: Theme.controlSize.iconButton
                                    Layout.preferredHeight: Theme.controlSize.iconButton
                                    color: wiredRow.highlighted ? Theme.textOnAccent : Theme.muted
                                }
                            ]
                        }
                    }
                }
            }

            // Wi-Fi: only with a Wi-Fi device.
            DeviceSection {
                id: wifiSection
                rowRep: wifiRep
                visible: Network.hasWifi
                width: body.width
                spacing: Theme.size.spacing

                Row {
                    spacing: Theme.size.spacing

                    SectionLabel {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Wi-Fi"
                    }
                    // "Searching" with a pulsing dot while scanning.
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: Network.scanning
                        spacing: Theme.size.spacing / 2

                        Rectangle {
                            id: dot
                            anchors.verticalCenter: parent.verticalCenter
                            width: Theme.btPulseDot
                            height: Theme.btPulseDot
                            radius: width / 2
                            color: Theme.muted

                            SequentialAnimation on opacity {
                                loops: Animation.Infinite
                                running: dot.visible
                                NumberAnimation {
                                    from: Theme.btPulseMinOpacity
                                    to: 1
                                    duration: Theme.btPulseMs
                                    easing.type: Easing.InOutQuad
                                }
                                NumberAnimation {
                                    from: 1
                                    to: Theme.btPulseMinOpacity
                                    duration: Theme.btPulseMs
                                    easing.type: Easing.InOutQuad
                                }
                            }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Searching"
                            color: Theme.muted
                            font.family: Theme.font.ui
                            font.pixelSize: Theme.font.secondary
                        }
                    }
                }

                // Wi-Fi is off: a card replaces the rows.
                Rectangle {
                    visible: !Network.wifiEnabled
                    width: wifiSection.width
                    height: Theme.btOffCardHeight
                    radius: Theme.cardRadius
                    color: Theme.panel

                    Column {
                        anchors.centerIn: parent
                        spacing: Theme.size.spacing / 2

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "Wi-Fi is off"
                            color: Theme.text
                            font.family: Theme.font.ui
                            font.weight: Theme.font.medium
                            font.pixelSize: Theme.font.body
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: Network.wifiHardwareOff ? "Turned off by a hardware switch" : "Turn it on to see networks"
                            color: Theme.muted
                            font.family: Theme.font.ui
                            font.pixelSize: Theme.font.secondary
                        }
                    }
                }

                Repeater {
                    id: wifiRep
                    model: Network.wifiEnabled ? root.ordered : []

                    // One network: its row and, under it, the password field.
                    delegate: Column {
                        id: net

                        required property var modelData
                        readonly property bool asking: root.pendingName === modelData.name
                        // The KeyNav item (see root.rowOf).
                        readonly property Item row: netRow

                        width: wifiSection.width
                        spacing: Theme.size.spacing / 2

                        ListRow {
                            id: netRow

                            // Finds the row again after a re-sort (KeyNav).
                            readonly property string navKey: net.modelData.name
                            readonly property bool showActions: (hovered || selected) && !net.modelData.busy

                            width: net.width
                            icon: root.strengthGlyph(net.modelData.strength)
                            title: net.modelData.name
                            subtitle: net.modelData.status
                            subtitleWarning: net.modelData.failed && !highlighted
                            highlighted: net.modelData.connected
                            dismissOnDelete: net.modelData.known
                            extrasWidth: net.modelData.failed && !showActions ? 0 : Theme.btRowActionsWidth
                            onActivated: root.choose(net.modelData)
                            onDismissRequested: Network.forget(net.modelData)

                            extras: [
                                PillButton {
                                    visible: netRow.showActions
                                    text: net.modelData.connected ? "Disconnect" : "Connect"
                                    accentRow: netRow.highlighted
                                    onClicked: root.choose(net.modelData)
                                },
                                GhostButton {
                                    visible: netRow.showActions && net.modelData.known
                                    icon: Theme.iconForget
                                    tooltip: "Forget " + net.modelData.name
                                    accentRow: netRow.highlighted
                                    onClicked: Network.forget(net.modelData)
                                },
                                Spinner {
                                    visible: net.modelData.busy
                                    Layout.preferredWidth: Theme.controlSize.iconButton
                                    Layout.preferredHeight: Theme.controlSize.iconButton
                                    color: netRow.highlighted ? Theme.textOnAccent : Theme.muted
                                }
                            ]
                        }
                        Rectangle {
                            visible: net.asking
                            width: net.width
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
                                focus: net.asking
                                onTextChanged: {
                                    if (visible)
                                        root.typed = text;
                                }
                                // Shown: take the keys (also when the rows were
                                // rebuilt while the field was open).
                                function shown(): void {
                                    field.text = root.typed;
                                    root.activeField = field;
                                    field.forceActiveFocus();
                                }
                                Component.onCompleted: {
                                    if (visible)
                                        shown();
                                }
                                onVisibleChanged: {
                                    if (visible) {
                                        shown();
                                    } else {
                                        // The typed password does not outlive the field.
                                        text = "";
                                        if (root.activeField === field)
                                            root.activeField = null;
                                    }
                                }
                                Keys.onEscapePressed: event => {
                                    event.accepted = true;
                                    root.closeField();
                                }
                                // Enter connects, and only that: if the network
                                // no longer needs a password (connected or
                                // saved meanwhile) it just closes the field,
                                // so a submit can never disconnect.
                                onAccepted: {
                                    if (text === "")
                                        return;
                                    const password = text;
                                    const e = net.modelData;
                                    root.closeField();
                                    if (e.needsPassword && !e.connected)
                                        Network.activate(e, password);
                                }
                            }
                        }
                    }
                }

                Text {
                    visible: Network.wifiEnabled && root.ordered.length === 0
                    text: "No networks found"
                    color: Theme.muted
                    font.family: Theme.font.ui
                    font.pixelSize: Theme.font.secondary
                }
            }

            // No wired device with a cable and no Wi-Fi device.
            Text {
                visible: root.nothing
                text: "No network connections"
                color: Theme.muted
                font.family: Theme.font.ui
                font.pixelSize: Theme.font.secondary
            }

            // Footer: a separator, then the settings row.
            Column {
                width: body.width
                spacing: Theme.btFooterGap

                Rectangle {
                    width: parent.width
                    height: Theme.hairline
                    color: Theme.separator
                }
                MenuRow {
                    id: settingsRow
                    width: parent.width
                    height: Theme.btFooterRowHeight
                    text: "More network settings"
                    glyph: Theme.iconOpenExternal
                    onActivated: {
                        Network.openSettings();
                        Panels.close();
                    }
                }
            }
        }
    }

    // Dev only (QS_DEBUG=1, while the control center is live): the password
    // field without real keys. `password <text>` fills the open field and
    // submits it like Enter, `esc` acts like Esc in the field, `state`
    // prints the page's state as JSON.
    IpcHandler {
        target: "svc-netpage"
        enabled: root.live && Panels.debugEnabled

        function password(text: string): string {
            if (!Network.fake)
                return "refused: not in fake mode";
            const f = root.activeField;
            if (!f)
                return "no field";
            f.text = text;
            f.accepted();
            return "ok";
        }
        function esc(): void {
            root.closeField();
        }
        function state(): string {
            return JSON.stringify({
                pendingName: root.pendingName,
                needsKeyboard: root.needsKeyboard,
                fieldFocus: root.activeField ? root.activeField.activeFocus : false,
                clickGuard: root.clickGuard,
                order: root.ordered.map(e => e.name)
            });
        }
    }
}
