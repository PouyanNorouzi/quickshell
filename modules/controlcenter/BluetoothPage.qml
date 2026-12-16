pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components
import qs.modules.popouts

// The Bluetooth device page of the control center (design: Control center,
// Bluetooth page). It replaces the control center's content in place: a
// header (back, title, on/off), the sections Connected / Paired / Available,
// and a "More Bluetooth settings" row. Reads and drives the Bluetooth
// service only. Searches for devices while it exists.
//
// Keys (through the control center's KeyNav, see navItems): Enter/Space runs
// the selected row's action (connect, disconnect, pair), Delete forgets a
// paired or connected device.
Item {
    id: root

    // The back button was used (the control center swaps back).
    signal backRequested

    readonly property int pad: Theme.controlCenter.padding
    // The scrolling part, for KeyNav.
    readonly property Flickable flick: scroller

    // Nothing to list at all (all three lists are empty).
    readonly property bool allEmpty: Bluetooth.connected.length === 0 && Bluetooth.paired.length === 0 && Bluetooth.discovered.length === 0

    // The selectable items in reading order: back, on/off, the device
    // rows, the settings row.
    function navItems(): var {
        const items = [backButton, powerButton];
        for (let i = 0; i < sectionRep.count; i++) {
            const rep = (sectionRep.itemAt(i) as DeviceSection)?.rowRep;
            for (let j = 0; rep && j < rep.count; j++)
                items.push(rep.itemAt(j));
        }
        items.push(settingsRow);
        return items;
    }

    function entriesOf(key: string): var {
        return key === "connected" ? Bluetooth.connected : key === "paired" ? Bluetooth.paired : Bluetooth.discovered;
    }
    function glyphOf(kind: string): string {
        switch (kind) {
        case "headset":
            return Theme.iconBtHeadset;
        case "gamepad":
            return Theme.iconBtGamepad;
        case "keyboard":
            return Theme.iconBtKeyboard;
        case "mouse":
            return Theme.iconBtMouse;
        case "phone":
            return Theme.iconBtPhone;
        case "speaker":
            return Theme.iconBtSpeaker;
        }
        return Theme.icons.bluetooth;
    }
    function actionOf(key: string): string {
        return key === "connected" ? "Disconnect" : key === "paired" ? "Connect" : "Pair";
    }

    // Top of the scrolling part: under the header.
    readonly property real scrollTop: root.pad + Theme.controlSize.iconButton + Theme.controlCenter.sectionGap

    implicitHeight: root.scrollTop + body.implicitHeight + root.pad

    Component.onCompleted: Bluetooth.scan()
    Component.onDestruction: Bluetooth.stopScan()

    // Turned on while the page is shown: start searching.
    Connections {
        target: Bluetooth
        function onEnabledChanged(): void {
            if (Bluetooth.enabled)
                Bluetooth.scan();
        }
    }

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
            text: "Bluetooth"
            color: Theme.text
            font.family: Theme.font.ui
            font.weight: Theme.font.semibold
            font.pixelSize: Theme.font.body
        }
        IconButton {
            id: powerButton
            enabled: Bluetooth.available
            icon: Bluetooth.enabled ? Theme.icons.bluetooth : Theme.icons.bluetoothOff
            checked: Bluetooth.enabled
            tooltip: Bluetooth.enabled ? "Turn Bluetooth off" : "Turn Bluetooth on"
            onClicked: Bluetooth.toggle()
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

            // No adapter, or Bluetooth is off: a card replaces the sections.
            Rectangle {
                visible: !Bluetooth.enabled
                width: body.width
                height: Theme.btOffCardHeight
                radius: Theme.cardRadius
                color: Theme.panel

                Column {
                    anchors.centerIn: parent
                    spacing: Theme.size.spacing / 2

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Bluetooth.available ? "Bluetooth is off" : "No Bluetooth adapter"
                        color: Bluetooth.available ? Theme.text : Theme.muted
                        font.family: Theme.font.ui
                        font.weight: Theme.font.medium
                        font.pixelSize: Theme.font.body
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: Bluetooth.available
                        text: "Turn it on to see your devices"
                        color: Theme.muted
                        font.family: Theme.font.ui
                        font.pixelSize: Theme.font.secondary
                    }
                }
            }

            Repeater {
                id: sectionRep
                model: Bluetooth.enabled ? [
                    {
                        key: "connected",
                        label: "Connected"
                    },
                    {
                        key: "paired",
                        label: "Paired"
                    },
                    {
                        key: "available",
                        label: "Available"
                    }
                ] : []

                delegate: DeviceSection {
                    id: sec

                    required property var modelData
                    readonly property string key: modelData.key
                    readonly property bool isAvailable: key === "available"
                    readonly property var entries: root.entriesOf(key)

                    rowRep: devRep
                    // Empty sections are hidden; Available also shows while
                    // searching, and holds "No devices found" when nothing
                    // at all was found.
                    visible: entries.length > 0 || (isAvailable && (Bluetooth.scanning || root.allEmpty))
                    width: body.width
                    spacing: Theme.size.spacing

                    Row {
                        spacing: Theme.size.spacing

                        SectionLabel {
                            anchors.verticalCenter: parent.verticalCenter
                            text: sec.modelData.label
                        }
                        // "Searching" with a pulsing dot while discovering.
                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: sec.isAvailable && Bluetooth.scanning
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

                    Repeater {
                        id: devRep
                        model: sec.entries

                        delegate: ListRow {
                            id: row

                            required property var modelData
                            // Finds the row again after the lists rebuild (KeyNav).
                            readonly property string navKey: modelData.address
                            readonly property bool showActions: (hovered || selected) && !modelData.busy

                            width: sec.width
                            icon: root.glyphOf(modelData.kind)
                            title: modelData.name
                            subtitle: modelData.status
                            subtitleWarning: modelData.failed && !highlighted
                            // A failure text is long: it gets the room while no buttons show.
                            extrasWidth: modelData.failed && !showActions ? 0 : Theme.btRowActionsWidth
                            highlighted: sec.key === "connected"
                            dismissOnDelete: !sec.isAvailable
                            onActivated: Bluetooth.activate(modelData)
                            onDismissRequested: Bluetooth.forget(modelData)

                            extras: [
                                PillButton {
                                    visible: row.showActions
                                    text: root.actionOf(sec.key)
                                    accentRow: row.highlighted
                                    onClicked: Bluetooth.activate(row.modelData)
                                },
                                GhostButton {
                                    visible: row.showActions && !sec.isAvailable
                                    icon: Theme.iconForget
                                    tooltip: "Forget " + row.modelData.name
                                    accentRow: row.highlighted
                                    onClicked: Bluetooth.forget(row.modelData)
                                },
                                Spinner {
                                    visible: row.modelData.busy
                                    Layout.preferredWidth: Theme.controlSize.iconButton
                                    Layout.preferredHeight: Theme.controlSize.iconButton
                                    color: row.highlighted ? Theme.textOnAccent : Theme.muted
                                }
                            ]
                        }
                    }

                    Text {
                        visible: sec.isAvailable && root.allEmpty
                        text: "No devices found"
                        color: Theme.muted
                        font.family: Theme.font.ui
                        font.pixelSize: Theme.font.secondary
                    }
                }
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
                    text: "More Bluetooth settings"
                    glyph: Theme.iconOpenExternal
                    onActivated: {
                        Bluetooth.openSettings();
                        Panels.close();
                    }
                }
            }
        }
    }
}
