pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth as QsBt
import qs.config

// State for the Bluetooth tile and the Bluetooth page, from
// Quickshell.Bluetooth (BlueZ). Entry = { device, address, name, kind,
// status, busy, failed, battery } (docs/contracts.md).
Singleton {
    id: root

    // The Quickshell Bluetooth singleton, untyped: qmllint cannot resolve
    // the BluetoothAdapter type of its defaultAdapter.
    readonly property var bt: QsBt.Bluetooth

    // Items of a Quickshell object model (untyped for qmllint).
    function valuesOf(model: var): var {
        return model.values;
    }

    // Fake mode (dev): fake devices, no adapter calls.
    property bool fake: Quickshell.env("QS_DEBUG") === "1" && Quickshell.env("QS_BT_FAKE") === "1"
    property bool fakeEnabled: true
    // Fake mode: pretend there is no adapter.
    property bool fakeAvailable: true
    property bool fakeScanning: false
    // Next simulated connect/pair fails.
    property bool failNextAction: false
    // Fake devices: plain objects with the field names of BluetoothDevice.
    // state: 0 Disconnected, 1 Connected, 2 Disconnecting, 3 Connecting.
    property var fakeDevices: [
        {
            address: "AA:00:00:00:00:01",
            name: "Sony WH-1000XM5",
            deviceName: "Sony WH-1000XM5",
            icon: "audio-headset",
            state: 1,
            connected: true,
            paired: true,
            pairing: false,
            batteryAvailable: true,
            battery: 0.8
        },
        {
            address: "AA:00:00:00:00:02",
            name: "Xbox Controller",
            deviceName: "Xbox Controller",
            icon: "input-gaming",
            state: 0,
            connected: false,
            paired: true,
            pairing: false,
            batteryAvailable: false,
            battery: 0
        },
        {
            address: "AA:00:00:00:00:03",
            name: "",
            deviceName: "",
            icon: "",
            state: 0,
            connected: false,
            paired: true,
            pairing: false,
            batteryAvailable: false,
            battery: 0
        },
        {
            address: "AA:00:00:00:00:04",
            name: "Pixel 8",
            deviceName: "Pixel 8",
            icon: "phone",
            state: 0,
            connected: false,
            paired: false,
            pairing: false,
            batteryAvailable: false,
            battery: 0
        },
        {
            address: "AA:00:00:00:00:05",
            name: "Logitech MX Keys",
            deviceName: "Logitech MX Keys",
            // Fake: connects by itself once paired.
            autoConnect: true,
            icon: "input-keyboard",
            state: 0,
            connected: false,
            paired: false,
            pairing: false,
            batteryAvailable: false,
            battery: 0
        },
        {
            address: "AA:00:00:00:00:06",
            name: "AA-00-00-00-00-06",
            deviceName: "",
            icon: "",
            state: 0,
            connected: false,
            paired: false,
            pairing: false,
            batteryAvailable: false,
            battery: 0
        }
    ]

    // The default adapter, or null.
    readonly property var adapter: root.bt.defaultAdapter

    // A Bluetooth adapter exists. The tile is disabled when false.
    readonly property bool available: fake ? fakeAvailable : adapter !== null
    // The adapter is powered on.
    readonly property bool enabled: fake ? (fakeAvailable && fakeEnabled) : (adapter !== null && adapter.enabled)
    // The adapter is searching for devices.
    readonly property bool scanning: fake ? (fakeScanning && enabled) : (adapter !== null && adapter.discovering)

    // Per-address attempt state, kept across list rebuilds:
    // { op: "connect"|"pair"|"disconnect"|"", seenBusy, startedAt,
    //   failKind: "connect"|"pair"|"disconnect"|"", failUntil }.
    property var _track: ({})
    // Bumped when _track changes, so the lists rebuild.
    property int _rev: 0

    // All entries, in no particular order.
    readonly property var _entries: {
        const rev = _rev;
        // Nothing is listed while Bluetooth is off (stale lists, tile sub-label).
        const src = !enabled ? [] : fake ? fakeDevices : valuesOf(adapter.devices);
        const now = Date.now();
        const out = [];
        for (const d of src)
            out.push(_entryOf(d, _track[d.address], now));
        out.sort((a, b) => a.name.localeCompare(b.name));
        return rev >= 0 ? out : [];
    }
    // The three lists. They are reassigned only when what the page shows
    // changes (see _signature), so the page's rows are not rebuilt on every
    // change of the service.
    // Connected devices.
    property var connected: []
    // Paired devices that are not connected.
    property var paired: []
    // Unpaired devices with a real name (the contract calls this list
    // "available", but that name is the adapter-present bool).
    property var discovered: []

    property string _connectedSig: ""
    property string _pairedSig: ""
    property string _discoveredSig: ""

    function _signature(list: var): string {
        return list.map(e => [e.address, e.name, e.kind, e.status, e.busy, e.failed, e.battery].join("|")).join("\n");
    }
    function _refreshLists(): void {
        const c = _entries.filter(e => e.section === "connected");
        const p = _entries.filter(e => e.section === "paired");
        const d = _entries.filter(e => e.section === "available" && e.hasName);
        const cs = _signature(c);
        const ps = _signature(p);
        const ds = _signature(d);
        if (cs !== _connectedSig) {
            _connectedSig = cs;
            connected = c;
        }
        if (ps !== _pairedSig) {
            _pairedSig = ps;
            paired = p;
        }
        if (ds !== _discoveredSig) {
            _discoveredSig = ds;
            discovered = d;
        }
    }
    on_EntriesChanged: _refreshLists()
    Component.onCompleted: _refreshLists()

    // Number of connected devices.
    readonly property int connectedCount: connected.length
    // Name of the connected device for the tile's sub-label ("" if none or several).
    readonly property string connectedName: connected.length === 1 ? connected[0].name : ""

    function _kindOf(icon: string): string {
        if (icon.indexOf("headset") >= 0 || icon.indexOf("headphone") >= 0)
            return "headset";
        if (icon.indexOf("gaming") >= 0)
            return "gamepad";
        if (icon.indexOf("keyboard") >= 0)
            return "keyboard";
        if (icon.indexOf("mouse") >= 0)
            return "mouse";
        if (icon.indexOf("phone") >= 0)
            return "phone";
        if (icon.indexOf("speaker") >= 0 || icon.indexOf("audio-card") >= 0)
            return "speaker";
        return "other";
    }

    // BlueZ falls back to the address ("AA-BB-...") as the name.
    function _isAddressName(name: string, address: string): bool {
        const a = address.replace(/[:-]/g, "").toUpperCase();
        return name.replace(/[:-]/g, "").toUpperCase() === a;
    }

    function _entryOf(d: var, t: var, now: real): var {
        const address = d.address;
        const rawName = d.name || d.deviceName || "";
        const hasName = rawName !== "" && !_isAddressName(rawName, address);
        const op = t ? t.op : "";
        const failed = t !== undefined && t.failKind !== "" && t.failUntil > now;
        const battery = d.batteryAvailable ? Math.round(d.battery * 100) : -1;
        const pairingNow = d.pairing || op === "pair";
        const connecting = !pairingNow && (d.state === 3 || op === "connect");
        const disconnecting = d.state === 2 || op === "disconnect";
        const busy = !failed && (pairingNow || connecting || disconnecting);
        let status;
        if (failed)
            status = "Couldn't " + t.failKind + ". Try again";
        else if (pairingNow)
            status = "Pairing…";
        else if (connecting)
            status = "Connecting…";
        else if (disconnecting)
            status = "Disconnecting…";
        else if (d.connected)
            status = battery >= 0 ? "Connected · battery " + battery + " %" : "Connected";
        else if (d.paired)
            status = "Paired";
        else
            status = "Not paired";
        return {
            device: d,
            address: address,
            name: hasName ? rawName : address,
            hasName: hasName,
            kind: _kindOf(d.icon || ""),
            status: status,
            busy: busy,
            failed: failed,
            battery: battery,
            section: d.connected ? "connected" : (d.paired ? "paired" : "available")
        };
    }

    // Current source object for an address (real device or fake), or null.
    function _source(address: string): var {
        if (fake) {
            for (const d of fakeDevices) {
                if (d.address === address)
                    return d;
            }
            return null;
        }
        if (adapter === null)
            return null;
        for (const d of valuesOf(adapter.devices)) {
            if (d.address === address)
                return d;
        }
        return null;
    }

    function _trackOf(address: string): var {
        let t = _track[address];
        if (t === undefined) {
            t = {
                op: "",
                seenBusy: false,
                startedAt: 0,
                failKind: "",
                failUntil: 0
            };
            _track[address] = t;
        }
        return t;
    }

    function _begin(address: string, op: string): void {
        const t = _trackOf(address);
        t.op = op;
        t.seenBusy = false;
        t.startedAt = Date.now();
        t.failKind = "";
        t.failUntil = 0;
        opTimeout.restart();
        _rev++;
    }

    function _fail(address: string, kind: string): void {
        const t = _trackOf(address);
        t.op = "";
        t.failKind = kind;
        t.failUntil = Date.now() + Theme.btErrorShowMs;
        _armFailTimer();
        _rev++;
    }

    // Wakes up when the next error status is due to expire.
    function _armFailTimer(): void {
        const now = Date.now();
        let next = 0;
        for (const address of Object.keys(_track)) {
            const until = _track[address].failUntil;
            if (until > now && (next === 0 || until < next))
                next = until;
        }
        if (next === 0) {
            failTimer.stop();
            return;
        }
        failTimer.interval = next - now + 1;
        failTimer.restart();
    }

    function _end(address: string): void {
        _trackOf(address).op = "";
        _rev++;
    }

    // Looks at a device after one of its signals and moves its attempt on.
    function _advance(address: string): void {
        const t = _track[address];
        if (t === undefined || t.op === "")
            return;
        const d = _source(address);
        if (d === null) {
            _end(address);
            return;
        }
        if (t.op === "connect") {
            if (d.state === 3)
                t.seenBusy = true;
            if (d.connected)
                _end(address);
            else if (d.state === 0 && t.seenBusy)
                _fail(address, "connect");
        } else if (t.op === "disconnect") {
            if (d.state === 2)
                t.seenBusy = true;
            if (!d.connected && d.state === 0)
                _end(address);
            else if (d.state === 1 && t.seenBusy)
                // Quickshell sets the state back to Connected on failure.
                _fail(address, "disconnect");
        } else if (t.op === "pair") {
            if (d.pairing)
                t.seenBusy = true;
            if (d.paired) {
                if (!fake)
                    d.trusted = true;
                if (d.connected) {
                    // Some devices connect by themselves once paired;
                    // connect() would do nothing and the row would hang.
                    _end(address);
                    return;
                }
                t.op = "connect";
                t.seenBusy = false;
                t.startedAt = Date.now();
                _rev++;
                if (fake)
                    _fakeStart(address, "connect");
                else
                    d.connect();
            } else if (!d.pairing && t.seenBusy) {
                // `paired` may flip just after `pairing` ends: look again
                // before calling it a failure.
                _recheckPair(address);
            }
        }
    }

    // Addresses whose pairing ended without `paired`; looked at again after
    // Theme.btPairRecheckMs.
    property var _recheck: []
    function _recheckPair(address: string): void {
        if (_recheck.indexOf(address) < 0)
            _recheck = _recheck.concat([address]);
        recheckTimer.restart();
    }
    function _recheckDone(): void {
        const list = _recheck;
        _recheck = [];
        for (const address of list) {
            const t = _track[address];
            if (t === undefined || t.op !== "pair")
                continue;
            const d = _source(address);
            if (d !== null && d.paired)
                _advance(address);
            else
                _fail(address, "pair");
        }
    }

    function _watch(watcher: var): void {
        watcher.touched.connect(address => _advance(address));
    }

    function _brief(list: var): var {
        return list.map(e => ({
                    address: e.address,
                    name: e.name,
                    kind: e.kind,
                    status: e.status,
                    busy: e.busy,
                    failed: e.failed,
                    battery: e.battery
                }));
    }

    function _entryAddress(entry: var): string {
        return entry ? entry.address : "";
    }

    function setEnabled(value: bool): void {
        if (fake)
            fakeEnabled = value;
        else if (adapter !== null)
            adapter.enabled = value;
    }
    function toggle(): void {
        setEnabled(!enabled);
    }

    // The page wants discovery (between scan() and stopScan()).
    property bool scanWanted: false
    // stopScan() ran while discovery was not on yet: stop it once it starts.
    property bool _stopPending: false

    // Start or stop searching for devices (the page calls these on show / hide).
    function scan(): void {
        scanWanted = true;
        _stopPending = false;
        if (fake)
            fakeScanning = enabled;
        else if (adapter !== null && adapter.enabled)
            adapter.discovering = true;
    }
    function stopScan(): void {
        scanWanted = false;
        if (fake) {
            fakeScanning = false;
        } else if (adapter !== null) {
            // BlueZ starts discovery asynchronously: it may only turn on
            // after this call.
            _stopPending = !adapter.discovering;
            adapter.discovering = false;
        }
    }

    // Discovery came on after stopScan(): stop it.
    Connections {
        target: root.adapter
        function onDiscoveringChanged(): void {
            if (root.adapter.discovering && root._stopPending && !root.scanWanted) {
                root._stopPending = false;
                root.adapter.discovering = false;
            } else if (!root.adapter.discovering) {
                root._stopPending = false;
            }
        }
    }

    function connectDevice(entry: var): void {
        const address = _entryAddress(entry);
        const d = _source(address);
        if (d === null || d.connected)
            return;
        _begin(address, "connect");
        if (fake)
            _fakeStart(address, "connect");
        else
            d.connect();
    }
    function disconnectDevice(entry: var): void {
        const address = _entryAddress(entry);
        const d = _source(address);
        if (d === null)
            return;
        _begin(address, "disconnect");
        if (fake)
            _fakeStart(address, "disconnect");
        else
            d.disconnect();
    }
    // Pair, then trust, then connect once paired.
    function pairAndConnect(entry: var): void {
        const address = _entryAddress(entry);
        const d = _source(address);
        if (d === null)
            return;
        _begin(address, "pair");
        if (fake)
            _fakeStart(address, "pair");
        else
            d.pair();
    }
    function forget(entry: var): void {
        const address = _entryAddress(entry);
        const d = _source(address);
        if (d === null)
            return;
        delete _track[address];
        if (fake)
            fakeDevices = fakeDevices.filter(f => f.address !== address);
        else
            d.forget();
        _rev++;
    }
    // Click on a row: connected -> disconnect, paired -> connect, else pair.
    function activate(entry: var): void {
        if (entry === null || entry === undefined || entry.busy)
            return;
        const d = _source(entry.address);
        if (d === null)
            return;
        if (d.connected)
            disconnectDevice(entry);
        else if (d.paired)
            connectDevice(entry);
        else
            pairAndConnect(entry);
    }
    function openSettings(): void {
        if (fake)
            console.log("Bluetooth: openSettings (fake: not started)");
        else
            Quickshell.execDetached(["blueman-manager"]);
    }

    // Fake mode: show the busy state, then resolve after Theme.btFakeStepMs.
    property var _fakePending: []
    function _fakePatch(address: string, patch: var): void {
        fakeDevices = fakeDevices.map(d => d.address === address ? Object.assign({}, d, patch) : d);
    }
    function _fakeStart(address: string, op: string): void {
        if (op === "connect")
            _fakePatch(address, {
                state: 3
            });
        else if (op === "disconnect")
            _fakePatch(address, {
                state: 2
            });
        else
            _fakePatch(address, {
                pairing: true
            });
        _advance(address);
        const p = _fakePending.filter(x => x.address !== address);
        p.push({
            address: address,
            op: op
        });
        _fakePending = p;
        fakeTimer.restart();
    }
    function _fakeResolve(): void {
        const p = _fakePending;
        _fakePending = [];
        const failing = failNextAction;
        for (const x of p) {
            if (x.op === "disconnect" && failing) {
                _fakePatch(x.address, {
                    state: 1
                });
            } else if (x.op === "disconnect") {
                _fakePatch(x.address, {
                    state: 0,
                    connected: false,
                    batteryAvailable: false
                });
            } else if (failing) {
                _fakePatch(x.address, {
                    state: 0,
                    pairing: false
                });
            } else if (x.op === "connect") {
                _fakePatch(x.address, {
                    state: 1,
                    connected: true
                });
            } else {
                const src = _source(x.address);
                _fakePatch(x.address, src !== null && src.autoConnect ? {
                    pairing: false,
                    paired: true,
                    state: 1,
                    connected: true
                } : {
                    pairing: false,
                    paired: true
                });
            }
            _advance(x.address);
        }
        if (failing)
            failNextAction = false;
    }

    Timer {
        id: fakeTimer
        interval: Theme.btFakeStepMs
        onTriggered: root._fakeResolve()
    }

    // Drops expired error statuses.
    Timer {
        id: failTimer
        onTriggered: {
            root._rev++;
            root._armFailTimer();
        }
    }

    Timer {
        id: recheckTimer
        interval: Theme.btPairRecheckMs
        onTriggered: root._recheckDone()
    }

    // An attempt with no result for too long counts as failed.
    Timer {
        id: opTimeout
        interval: Theme.btOpTimeoutMs
        onTriggered: {
            const now = Date.now();
            let again = false;
            for (const address of Object.keys(root._track)) {
                const t = root._track[address];
                if (t.op === "")
                    continue;
                if (now - t.startedAt >= Theme.btOpTimeoutMs)
                    root._fail(address, t.op);
                else
                    again = true;
            }
            if (again)
                opTimeout.restart();
        }
    }

    // Watches each real device to move attempts on.
    Instantiator {
        model: root.fake || root.adapter === null ? null : root.adapter.devices
        delegate: Connections {
            id: watch
            required property var modelData
            signal touched(address: string)
            target: watch.modelData
            function onStateChanged(): void {
                watch.touched(watch.modelData.address);
            }
            function onPairingChanged(): void {
                watch.touched(watch.modelData.address);
            }
            function onPairedChanged(): void {
                watch.touched(watch.modelData.address);
            }
        }
        onObjectAdded: (index, object) => root._watch(object)
    }

    // Dev only (QS_DEBUG=1): `qs ipc call svc-bluetooth state` prints the
    // public properties as JSON.
    IpcHandler {
        enabled: Quickshell.env("QS_DEBUG") === "1"
        target: "svc-bluetooth"

        function state(): string {
            return JSON.stringify({
                fake: root.fake,
                available: root.available,
                enabled: root.enabled,
                scanWanted: root.scanWanted,
                scanning: root.scanning,
                connectedCount: root.connectedCount,
                connectedName: root.connectedName,
                adapter: root.adapter ? root.adapter.name : "",
                connected: root._brief(root.connected),
                paired: root._brief(root.paired),
                discovered: root._brief(root.discovered)
            });
        }
        // Switch fake mode (the fake devices are reset).
        function fake(on: bool): void {
            root.fake = on;
        }
        // Fake mode: pretend there is no adapter.
        function fakeAdapter(on: bool): void {
            root.fakeAvailable = on;
        }
        function failNext(on: bool): void {
            root.failNextAction = on;
        }
        function setEnabled(on: bool): void {
            root.setEnabled(on);
        }
        function scan(on: bool): void {
            if (on)
                root.scan();
            else
                root.stopScan();
        }
        function find(address: string): var {
            for (const e of root._entries) {
                if (e.address === address)
                    return e;
            }
            return null;
        }
        // Click on a row, by address.
        function activate(address: string): void {
            root.activate(find(address));
        }
        function connectDevice(address: string): void {
            root.connectDevice(find(address));
        }
        function disconnectDevice(address: string): void {
            root.disconnectDevice(find(address));
        }
        function forget(address: string): void {
            root.forget(find(address));
        }
        function settings(): void {
            root.openSettings();
        }
    }
}
