pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import qs.config

// Wired and Wi-Fi state from Quickshell.Networking (NetworkManager backend),
// for the bar's network icon, the control center's network tile and the
// Network page (docs/contracts.md, Network service). Every Wi-Fi part is
// hidden while `hasWifi` is false; this PC is wired only today (eno1).
//
// Entries are one QtObject per wired device / Wi-Fi network, kept while the
// device or network exists: their fields update in place (bind to them).
// The arrays are replaced only when their members change.
//   wired: { device, name, connected, linkSpeed, hasProfile, status, busy, failed }
//          name: the id of the first connection profile (nmSettings[0].id:
//          "Wired connection 1"; WiredDevice.network.name is the interface
//          name), else the device name.
//   Wi-Fi: { network, name, strength, secured, known, connected,
//            needsPassword, status, busy, failed }
//
// Fake mode (dev, QS_DEBUG=1 and QS_NET_FAKE=1, forced by tools/lib.sh for
// every test shell): fake devices and networks, and no NetworkManager call
// at all. `svc-network` helpers switch the fake Wi-Fi device, the cable,
// the radio and a failing next operation.
//
// UNTESTED on this PC: everything Wi-Fi on real hardware (no Wi-Fi device).
// It is written against the 0.3.2 qmltypes and exercised in fake mode.
Singleton {
    id: root

    // Items of a Quickshell object model (untyped for qmllint).
    function valuesOf(model: var): var {
        return model.values;
    }

    // Fake mode (dev): fake devices, no Networking calls. Fixed at start:
    // there is no switch back to the real NetworkManager.
    readonly property bool fake: Quickshell.env("QS_DEBUG") === "1" && Quickshell.env("QS_NET_FAKE") === "1"
    // Fake mode: a Wi-Fi device exists (off by default: like this PC).
    property bool fakeWifi: false
    // Fake mode: the Wi-Fi radio is on.
    property bool fakeWifiEnabled: true
    // Fake mode: the hardware (rfkill) switch has Wi-Fi off.
    property bool fakeWifiHardwareOff: false
    // Fake mode: the next operation fails.
    property bool fakeFail: false

    // All network devices (fake: the fake wired device, plus the fake Wi-Fi
    // device while fakeWifi).
    readonly property var devices: fake ? (fakeWifi ? [fakeWired, fakeWifiDevice] : [fakeWired]) : valuesOf(Networking.devices)
    // The first Wi-Fi device, or null.
    readonly property var wifiDevice: {
        for (const d of devices) {
            if (d.type === DeviceType.Wifi)
                return d;
        }
        return null;
    }
    // Wired devices (with or without a cable).
    readonly property var wiredDevices: devices.filter(d => d.type === DeviceType.Wired)

    // A wired device is connected.
    readonly property bool wired: wiredDevices.some(d => d.connected)
    // A Wi-Fi device exists.
    readonly property bool hasWifi: wifiDevice !== null
    // A hardware switch has Wi-Fi off: Wi-Fi counts as off and can't be
    // turned on from here.
    readonly property bool wifiHardwareOff: hasWifi && (fake ? fakeWifiHardwareOff : !Networking.wifiHardwareEnabled)
    // Wi-Fi radio is on (software and hardware switch).
    readonly property bool wifiEnabled: hasWifi && !wifiHardwareOff && (fake ? fakeWifiEnabled : Networking.wifiEnabled)
    // Connected to a Wi-Fi network.
    readonly property bool wifiConnected: wifiDevice !== null && wifiDevice.connected
    // Any connection is up.
    readonly property bool connected: wired || wifiConnected
    // SSID and signal 0-100 of the connected Wi-Fi network.
    readonly property string ssid: connectedEntry ? connectedEntry.name : ""
    readonly property int strength: connectedEntry ? connectedEntry.strength : 0

    // A scan is running.
    readonly property bool scanning: wifiDevice !== null && wifiEnabled && wifiDevice.scannerEnabled

    // ---- Entries ----

    // Wired entries: wired devices with a cable plugged in (hasLink).
    property var wiredEntries: []
    // The tile's sublabel: the connected wired entry's name, else "".
    readonly property string wiredName: {
        for (const e of wiredEntries) {
            if (e.connected)
                return e.name;
        }
        return "";
    }
    // Wi-Fi entries: connected first, then by strength (sorted when members
    // change; the page re-sorts itself).
    property var networks: []
    // The entry of the connected Wi-Fi network, or null.
    readonly property var connectedEntry: {
        for (const e of networks) {
            if (e.connected)
                return e;
        }
        return null;
    }

    // Members that drive the rebuilds (reading hasLink / name here makes the
    // lists follow cables and named networks).
    readonly property var wiredMembers: wiredDevices.filter(d => d.hasLink)
    readonly property var wifiMembers: wifiDevice === null || !wifiEnabled ? [] : (fake ? wifiDevice.networks : valuesOf(wifiDevice.networks)).filter(n => n.name !== "")
    onWiredMembersChanged: rebuildWired()
    onWifiMembersChanged: rebuildWifi()
    Component.onCompleted: {
        createFakeNetworks();
        rebuildWired();
        rebuildWifi();
    }

    // Busy/failed/status shared by both kinds of entry. `source` is the
    // object whose `state` tells the progress: the wired device, or the
    // Wi-Fi network.
    //   op: "connect" | "disconnect" | "" (the attempt this shell started)
    //   failKind: "connect" | "disconnect" | "" while the failure shows.

    Component {
        id: wiredComp

        QtObject {
            id: we
            required property var device
            readonly property var source: device
            readonly property bool isWifi: false
            // The device's one generic network (exists while hasLink; its
            // name is the interface name).
            readonly property var profile: device.network ?? null
            // Its NetworkManager connection profiles (NMSettings, untyped:
            // not in the qmltypes), each with `id` and `uuid`.
            readonly property var settings: profile ? (profile.nmSettings ?? null) : null
            readonly property string profileName: settings && settings.length > 0 && settings[0] ? (settings[0].id ?? "") : ""
            readonly property string name: profileName !== "" ? profileName : device.name
            readonly property bool connected: device.connected
            readonly property int linkSpeed: device.linkSpeed ?? 0
            // A connection profile exists (else there is nothing to connect).
            readonly property bool hasProfile: profile !== null && settings !== null && settings.length > 0
            readonly property int state: device.state
            property string op: ""
            property bool seenBusy: false
            property real startedAt: 0
            property string failKind: ""
            property real failUntil: 0
            // A failure the state has since overtaken doesn't show.
            readonly property bool failed: failKind !== "" && !(failKind === "connect" && connected) && !(failKind === "disconnect" && !connected)
            readonly property bool busy: !failed && (op !== "" || state === ConnectionState.Connecting || state === ConnectionState.Disconnecting)
            readonly property string status: root.wiredStatus(we)
            onStateChanged: root.advance(we)
            onConnectedChanged: root.advance(we)
        }
    }

    Component {
        id: wifiComp

        QtObject {
            id: ne
            required property var network
            readonly property var source: network
            readonly property bool isWifi: true
            readonly property string name: network.name
            readonly property int strength: Math.round(network.signalStrength * 100)
            // Open and Owe (enhanced open) take no credentials.
            readonly property bool secured: network.security !== WifiSecurityType.Open && network.security !== WifiSecurityType.Owe
            // Pre-shared key or WEP key: the page's password field. Other
            // secured types (EAP / enterprise, unknown) connect plainly and
            // nm-applet, NetworkManager's secret agent, asks.
            readonly property bool takesKey: [WifiSecurityType.Wpa2Psk, WifiSecurityType.WpaPsk, WifiSecurityType.Sae, WifiSecurityType.StaticWep].includes(network.security)
            readonly property bool known: network.known
            readonly property bool connected: network.connected
            readonly property bool needsPassword: takesKey && !known && !connected
            readonly property int state: network.state
            property string op: ""
            property bool seenBusy: false
            property real startedAt: 0
            property string failKind: ""
            property real failUntil: 0
            // A failure the state has since overtaken doesn't show.
            readonly property bool failed: failKind !== "" && !(failKind === "connect" && connected) && !(failKind === "disconnect" && !connected)
            readonly property bool busy: !failed && (op !== "" || network.stateChanging || state === ConnectionState.Connecting || state === ConnectionState.Disconnecting)
            readonly property string status: root.wifiStatus(ne)
            onStateChanged: root.advance(ne)
            onConnectedChanged: root.advance(ne)
        }
    }

    function busyStatus(e: var): string {
        if (e.op === "disconnect" || (e.op === "" && e.state === ConnectionState.Disconnecting))
            return "Disconnecting…";
        return "Connecting…";
    }
    function speedText(mbps: int): string {
        if (mbps <= 0)
            return "";
        if (mbps >= 1000)
            return (Math.round(mbps / 100) / 10) + " Gb/s";
        return mbps + " Mb/s";
    }
    function wiredStatus(e: var): string {
        if (e.failed)
            return "Couldn't " + e.failKind + ". Try again";
        if (e.busy)
            return busyStatus(e);
        if (e.connected) {
            const speed = speedText(e.linkSpeed);
            return speed !== "" ? "Connected · " + speed : "Connected";
        }
        return "Not connected";
    }
    function wifiStatus(e: var): string {
        if (e.failed)
            return "Couldn't " + e.failKind + ". Try again";
        if (e.busy)
            return busyStatus(e);
        const parts = [];
        if (e.connected)
            parts.push("Connected");
        else if (e.known)
            parts.push("Saved");
        if (e.secured)
            parts.push("Secured");
        else if (!e.connected && !e.known)
            parts.push("Open");
        return parts.join(" · ");
    }

    // Keep existing entries, create new ones, destroy the gone.
    function rebuildWired(): void {
        const old = wiredEntries;
        const list = [];
        for (const d of wiredMembers) {
            let e = old.find(x => x.device === d);
            if (!e)
                e = wiredComp.createObject(root, {
                    device: d
                });
            list.push(e);
        }
        if (list.length === old.length && list.every((e, i) => e === old[i]))
            return;
        for (const e of old) {
            if (list.indexOf(e) < 0)
                e.destroy();
        }
        wiredEntries = list;
    }
    function rebuildWifi(): void {
        const old = networks;
        const list = [];
        for (const n of wifiMembers) {
            let e = old.find(x => x.network === n);
            if (!e)
                e = wifiComp.createObject(root, {
                    network: n
                });
            list.push(e);
        }
        const same = list.length === old.length && list.every(e => old.indexOf(e) >= 0);
        if (same)
            return;
        for (const e of old) {
            if (list.indexOf(e) < 0)
                e.destroy();
        }
        list.sort((a, b) => (b.connected ? 1 : 0) - (a.connected ? 1 : 0) || b.strength - a.strength);
        networks = list;
    }

    // ---- Operation tracking (like services/Bluetooth.qml) ----

    function begin(e: var, op: string): void {
        e.op = op;
        e.seenBusy = false;
        e.startedAt = Date.now();
        e.failKind = "";
        e.failUntil = 0;
        opTimeout.restart();
    }
    function fail(e: var, kind: string): void {
        e.op = "";
        e.failKind = kind;
        e.failUntil = Date.now() + Theme.btErrorShowMs;
        armFailTimer();
    }
    function allEntries(): var {
        return wiredEntries.concat(networks);
    }
    // Wakes up when the next failure text is due to go.
    function armFailTimer(): void {
        const now = Date.now();
        let next = 0;
        for (const e of allEntries()) {
            if (e.failKind !== "" && (next === 0 || e.failUntil < next))
                next = e.failUntil;
        }
        if (next === 0) {
            failTimer.stop();
            return;
        }
        failTimer.interval = Math.max(1, next - now + 1);
        failTimer.restart();
    }
    function expireFailures(): void {
        const now = Date.now();
        for (const e of allEntries()) {
            if (e.failKind !== "" && e.failUntil <= now)
                e.failKind = "";
        }
        armFailTimer();
    }

    // Moves an attempt on after a state change of its entry.
    function advance(e: var): void {
        // Connected after all (e.g. NetworkManager retried): the old connect
        // failure goes; likewise a disconnect failure once disconnected.
        if ((e.failKind === "connect" && e.connected) || (e.failKind === "disconnect" && !e.connected))
            e.failKind = "";
        if (e.op === "connect") {
            if (e.state === ConnectionState.Connecting)
                e.seenBusy = true;
            if (e.connected && e.state !== ConnectionState.Connecting)
                e.op = "";
            else if (e.state === ConnectionState.Disconnected && e.seenBusy)
                fail(e, "connect");
        } else if (e.op === "disconnect") {
            if (e.state === ConnectionState.Disconnecting)
                e.seenBusy = true;
            if (!e.connected && e.state === ConnectionState.Disconnected)
                e.op = "";
            else if (e.state === ConnectionState.Connected && e.seenBusy)
                fail(e, "disconnect");
        }
    }
    // NetworkManager reported a failed activation.
    // Only an attempt this shell started shows the failure (not an
    // autoconnect of a row nobody touched).
    function connectionFailed(e: var): void {
        if (e.op === "connect")
            fail(e, "connect");
    }

    // Connection failures of every entry (the wired device's profile, or
    // the Wi-Fi network).
    Instantiator {
        model: root.wiredEntries.concat(root.networks)
        delegate: Connections {
            id: watch
            required property var modelData
            target: watch.modelData.isWifi ? watch.modelData.network : watch.modelData.profile
            function onConnectionFailed(): void {
                root.connectionFailed(watch.modelData);
            }
        }
    }

    // ---- Actions ----

    function setWifiEnabled(value: bool): void {
        if (!hasWifi || wifiHardwareOff)
            return;
        if (fake)
            fakeSetWifiEnabled(value);
        else
            Networking.wifiEnabled = value;
    }
    function toggleWifi(): void {
        setWifiEnabled(!wifiEnabled);
    }

    // Start scanning. Scanning continues until stopScan(); the Network page
    // calls scan() when it is shown and stopScan() when it goes. If Wi-Fi
    // is off, the request is kept and scanning starts when it is turned on.
    function scan(): void {
        scanRequests += 1;
        applyScan();
    }
    // Open scan() calls minus stopScan() calls; scanning while > 0.
    property int scanRequests: 0
    readonly property bool wantScan: scanRequests > 0
    onWifiEnabledChanged: applyScan()
    onWifiDeviceChanged: applyScan()
    function applyScan(): void {
        if (wifiDevice === null || !wantScan || !wifiEnabled)
            return;
        if (fake)
            fakeWifiDevice.scannerEnabled = true;
        else
            wifiDevice.scannerEnabled = true;
    }
    // Stop scanning (no background polling).
    function stopScan(): void {
        scanRequests = Math.max(0, scanRequests - 1);
        if (wifiDevice === null || scanRequests > 0)
            return;
        if (fake)
            fakeWifiDevice.scannerEnabled = false;
        else
            wifiDevice.scannerEnabled = false;
    }

    // A Wi-Fi row's action: connected -> disconnect; else connect, with
    // `password` for a new secured network ("" otherwise).
    function activate(entry: var, password: string): void {
        if (!entry || !entry.isWifi || entry.busy)
            return;
        if (entry.connected) {
            begin(entry, "disconnect");
            if (fake)
                fakeStart(entry, "disconnect", "");
            else
                entry.network.disconnect();
            return;
        }
        if (entry.needsPassword && password === "")
            return;
        begin(entry, "connect");
        if (fake)
            fakeStart(entry, "connect", password);
        else if (password !== "")
            entry.network.connectWithPsk(password);
        else
            entry.network.connect();
    }
    // An Ethernet row's button: connect the device's connection profile, or
    // disconnect the device.
    function activateWired(entry: var): void {
        if (!entry || entry.isWifi || entry.busy)
            return;
        if (entry.connected) {
            begin(entry, "disconnect");
            if (fake)
                fakeStart(entry, "disconnect", "");
            else
                entry.device.disconnect();
            return;
        }
        if (!entry.hasProfile)
            return;
        begin(entry, "connect");
        if (fake)
            fakeStart(entry, "connect", "");
        else
            entry.profile.connect();
    }
    // Forget a saved Wi-Fi network.
    function forget(entry: var): void {
        if (!entry || !entry.isWifi || entry.busy || !entry.known)
            return;
        entry.failKind = "";
        if (fake)
            fakeForget(entry.network);
        else
            entry.network.forget();
    }
    function openSettings(): void {
        if (fake)
            console.log("Network: openSettings (fake: not started)");
        else
            Quickshell.execDetached(["nm-connection-editor"]);
    }

    // ---- Fake mode ----

    // A fake wired device "eno1" with the profile "Wired connection 1".
    QtObject {
        id: fakeWiredProfile
        signal connectionFailed(int reason)
        // Like the real one: the interface name; the profile name comes from
        // nmSettings.
        property string name: "eno1"
        property var nmSettings: [
            {
                id: "Wired connection 1",
                uuid: "00000000-0000-4000-8000-000000000001"
            }
        ]
        property int state: ConnectionState.Connected
        property bool connected: true
    }
    QtObject {
        id: fakeWired
        property int type: DeviceType.Wired
        property string name: "eno1"
        property var network: fakeWiredProfile
        property bool hasLink: true
        property int linkSpeed: 1000
        property bool connected: true
        property int state: ConnectionState.Connected
    }
    // A fake Wi-Fi device and its networks.
    QtObject {
        id: fakeWifiDevice
        property int type: DeviceType.Wifi
        property string name: "wlan0"
        property bool scannerEnabled: false
        property var networks: root.fakeNetworks
        readonly property bool connected: networks.some(n => n.connected)
    }
    // Fake Wi-Fi networks, created in fake mode only (fakeNetworks).
    Component {
        id: fakeNetComp

        QtObject {
            signal connectionFailed(int reason)
            property string name
            property real signalStrength
            property int security: WifiSecurityType.Wpa2Psk
            property bool known: false
            property bool connected: false
            property int state: ConnectionState.Disconnected
            property bool stateChanging: false
        }
    }
    // Connected + secured, saved + secured, open, new secured, and a hidden
    // one (no name: never listed).
    readonly property var fakeNetworkSpecs: [
        {
            name: "HomeNet",
            signalStrength: 0.82,
            known: true,
            connected: true,
            state: ConnectionState.Connected
        },
        {
            name: "HomeNet-5G",
            signalStrength: 0.64,
            known: true
        },
        {
            name: "Café Guest",
            signalStrength: 0.51,
            security: WifiSecurityType.Open
        },
        {
            name: "Neighbour",
            signalStrength: 0.38
        },
        // Enterprise (EAP): no password field, nm-applet asks.
        {
            name: "Campus",
            signalStrength: 0.3,
            security: WifiSecurityType.Wpa2Eap
        },
        {
            name: "",
            signalStrength: 0.7
        }
    ]
    property var fakeNetworks: []
    function createFakeNetworks(): void {
        if (fake)
            fakeNetworks = fakeNetworkSpecs.map(spec => fakeNetComp.createObject(root, spec));
    }

    function fakeSetWifiEnabled(value: bool): void {
        fakeWifiEnabled = value;
        if (!value) {
            for (const n of fakeNetworks) {
                n.connected = false;
                n.state = ConnectionState.Disconnected;
            }
        }
    }
    function fakeSetCable(on: bool): void {
        fakeWired.hasLink = on;
        if (!on) {
            fakeWired.connected = false;
            fakeWired.state = ConnectionState.Disconnected;
            fakeWiredProfile.connected = false;
        }
    }
    function fakeForget(n: var): void {
        n.known = false;
        n.connected = false;
        n.state = ConnectionState.Disconnected;
    }

    // Fake: show the busy state now, resolve after Theme.btFakeStepMs.
    property var fakePending: []
    // Pending records hold the fake source, not the entry: an entry can go
    // away meanwhile (Wi-Fi turned off, cable pulled).
    function fakeStart(e: var, op: string, password: string): void {
        const s = e.source;
        s.state = op === "connect" ? ConnectionState.Connecting : ConnectionState.Disconnecting;
        if (e.isWifi)
            s.stateChanging = true;
        fakePending = fakePending.filter(x => x.source !== s).concat([
            {
                source: s,
                isWifi: e.isWifi,
                op: op,
                password: password
            }
        ]);
        fakeTimer.restart();
    }
    function fakeResolve(): void {
        const pending = fakePending;
        fakePending = [];
        const failing = fakeFail;
        fakeFail = false;
        for (const x of pending) {
            const s = x.source;
            if (x.isWifi)
                s.stateChanging = false;
            if (failing) {
                s.state = x.op === "connect" ? ConnectionState.Disconnected : ConnectionState.Connected;
                if (x.op === "connect" && x.isWifi)
                    s.connectionFailed(ConnectionFailReason.WifiClientFailed);
                continue;
            }
            if (x.op === "disconnect") {
                s.connected = false;
                s.state = ConnectionState.Disconnected;
                if (!x.isWifi)
                    fakeWiredProfile.connected = false;
                continue;
            }
            if (x.isWifi) {
                // One Wi-Fi connection at a time; a connected network is saved.
                for (const n of fakeNetworks) {
                    if (n !== s && n.connected) {
                        n.connected = false;
                        n.state = ConnectionState.Disconnected;
                    }
                }
                s.known = true;
            } else {
                fakeWiredProfile.connected = true;
            }
            s.connected = true;
            s.state = ConnectionState.Connected;
        }
    }
    Timer {
        id: fakeTimer
        interval: Theme.btFakeStepMs
        onTriggered: root.fakeResolve()
    }

    // Drops expired failure texts.
    Timer {
        id: failTimer
        onTriggered: root.expireFailures()
    }

    // An attempt with no result for too long counts as failed.
    Timer {
        id: opTimeout
        interval: Theme.btOpTimeoutMs
        onTriggered: {
            const now = Date.now();
            let again = false;
            for (const e of root.allEntries()) {
                if (e.op === "")
                    continue;
                if (now - e.startedAt >= Theme.btOpTimeoutMs)
                    root.fail(e, e.op);
                else
                    again = true;
            }
            if (again)
                opTimeout.restart();
        }
    }

    // Dev only (QS_DEBUG=1): `qs ipc call svc-network state` prints the
    // public properties as JSON. The fake* helpers change the fake devices;
    // the action helpers work in fake mode only.
    IpcHandler {
        enabled: Quickshell.env("QS_DEBUG") === "1"
        target: "svc-network"

        function state(): string {
            return JSON.stringify({
                fake: root.fake,
                connected: root.connected,
                wired: root.wired,
                wiredName: root.wiredName,
                hasWifi: root.hasWifi,
                wifiEnabled: root.wifiEnabled,
                wifiHardwareOff: root.wifiHardwareOff,
                wifiConnected: root.wifiConnected,
                ssid: root.ssid,
                strength: root.strength,
                scanning: root.scanning,
                scanRequests: root.scanRequests,
                wiredEntries: root.wiredEntries.map(e => ({
                            device: e.device.name,
                            name: e.name,
                            connected: e.connected,
                            linkSpeed: e.linkSpeed,
                            hasProfile: e.hasProfile,
                            status: e.status,
                            busy: e.busy,
                            failed: e.failed
                        })),
                networks: root.networks.map(e => ({
                            name: e.name,
                            strength: e.strength,
                            secured: e.secured,
                            known: e.known,
                            connected: e.connected,
                            needsPassword: e.needsPassword,
                            status: e.status,
                            busy: e.busy,
                            failed: e.failed
                        })),
                devices: root.devices.map(d => d.name + ":" + DeviceType.toString(d.type) + ":" + d.connected)
            });
        }
        // Fake mode: a Wi-Fi device exists.
        function fakeWifi(on: bool): void {
            root.fakeWifi = on;
        }
        // Fake mode: the cable of the wired device is plugged in.
        function fakeCable(on: bool): void {
            root.fakeSetCable(on);
        }
        // Fake mode: the Wi-Fi radio is on.
        function fakeWifiEnabled(on: bool): void {
            root.fakeSetWifiEnabled(on);
        }
        // Fake mode: a hardware switch has Wi-Fi off.
        function fakeWifiHardwareOff(on: bool): void {
            root.fakeWifiHardwareOff = on;
            // The radio goes dark: nothing stays connected.
            if (on) {
                for (const n of root.fakeNetworks) {
                    n.connected = false;
                    n.state = ConnectionState.Disconnected;
                }
            }
        }
        // Fake mode: the next operation fails.
        function fakeFail(on: bool): void {
            root.fakeFail = on;
        }
        function find(name: string): var {
            return root.networks.find(e => e.name === name) ?? null;
        }
        // Fake mode only: a Wi-Fi row's action, by name ("" password for
        // saved and open networks).
        function activate(name: string, password: string): string {
            if (!root.fake)
                return "refused: not in fake mode";
            root.activate(find(name), password);
            return "ok";
        }
        // Fake mode only: an Ethernet row's button, by device name.
        function activateWired(device: string): string {
            if (!root.fake)
                return "refused: not in fake mode";
            root.activateWired(root.wiredEntries.find(e => e.device.name === device) ?? null);
            return "ok";
        }
        // Fake mode only: forget a saved network, by name.
        function forget(name: string): string {
            if (!root.fake)
                return "refused: not in fake mode";
            root.forget(find(name));
            return "ok";
        }
        // Fake mode only: "More network settings" (fake: only logs).
        function settings(): string {
            if (!root.fake)
                return "refused: not in fake mode";
            root.openSettings();
            return "ok";
        }
        // Fake mode: NetworkManager changes a Wi-Fi network by itself
        // (autoconnect, network lost), without an action from this shell.
        function fakeExternal(name: string, connected: bool): string {
            const n = root.fakeNetworks.find(x => x.name === name);
            if (!n)
                return "no such fake network";
            if (connected) {
                for (const o of root.fakeNetworks) {
                    if (o !== n && o.connected) {
                        o.connected = false;
                        o.state = ConnectionState.Disconnected;
                    }
                }
            }
            n.connected = connected;
            n.state = connected ? ConnectionState.Connected : ConnectionState.Disconnected;
            return "ok";
        }
        // Fake mode: NetworkManager reports a failed activation of a network
        // (connectionFailed) that this shell may not have started.
        function fakeFailSignal(name: string): string {
            const n = root.fakeNetworks.find(x => x.name === name);
            if (!n)
                return "no such fake network";
            n.connectionFailed(ConnectionFailReason.WifiClientFailed);
            return "ok";
        }
    }
}
