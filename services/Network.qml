pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking

// Wired and Wi-Fi state from Quickshell.Networking (NetworkManager backend).
// Every Wi-Fi control (tile, Wi-Fi list, Wi-Fi icon state) is hidden while
// `hasWifi` is false; this PC is wired only today (eno1).
//
// Wi-Fi network entries: { name: string, strength: int 0-100, secured: bool,
//   connected: bool, known: bool, network: the Quickshell Network object }
//
// UNTESTED on this PC: everything Wi-Fi (no Wi-Fi device). It is written
// against the 0.3.2 qmltypes only.
Singleton {
    id: root

    // Items of a Quickshell object model (untyped for qmllint).
    function valuesOf(model: var): var {
        return model.values;
    }

    // All network devices.
    readonly property var devices: valuesOf(Networking.devices)
    // The first Wi-Fi device, or null.
    readonly property var wifiDevice: {
        for (const d of devices) {
            if (d.type === DeviceType.Wifi)
                return d;
        }
        return null;
    }

    // Any connection is up.
    readonly property bool connected: {
        for (const d of devices) {
            if (d.connected)
                return true;
        }
        return false;
    }
    // A wired device is connected.
    readonly property bool wired: {
        for (const d of devices) {
            if (d.type === DeviceType.Wired && d.connected)
                return true;
        }
        return false;
    }
    // A Wi-Fi device exists.
    readonly property bool hasWifi: wifiDevice !== null
    // Wi-Fi radio is on (software switch).
    readonly property bool wifiEnabled: hasWifi && Networking.wifiEnabled
    // Connected to a Wi-Fi network.
    readonly property bool wifiConnected: wifiDevice !== null && wifiDevice.connected
    // SSID and signal 0-100 of the connected Wi-Fi network.
    readonly property string ssid: connectedEntry ? connectedEntry.name : ""
    readonly property int strength: connectedEntry ? connectedEntry.strength : 0
    // Visible Wi-Fi networks, strongest first. One entry object per Network,
    // kept for as long as the network is visible: its fields update in place
    // (bind to them), so a ListView does not recreate delegates on signal
    // ticks. The array itself is replaced (and re-sorted) only when networks
    // appear or disappear, so the order can drift from the live strengths
    // until then.
    property var networks: []
    // Network objects of the Wi-Fi device (membership only; drives rebuild).
    readonly property var members: wifiDevice === null ? [] : valuesOf(wifiDevice.networks)
    onMembersChanged: rebuild()
    Component.onCompleted: rebuild()

    // One entry; the fields follow the Network.
    Component {
        id: entryComp

        QtObject {
            required property var network
            readonly property string name: network.name
            readonly property int strength: Math.round(network.signalStrength * 100)
            readonly property bool secured: network.security !== WifiSecurityType.Open
            readonly property bool connected: network.connected
            readonly property bool known: network.known
        }
    }

    // Keep existing entries, create new ones, destroy the gone, then sort.
    function rebuild(): void {
        const old = networks;
        const list = [];
        for (const n of members) {
            if (n.name === "")
                continue;
            let e = old.find(x => x.network === n);
            if (!e)
                e = entryComp.createObject(root, {
                    network: n
                });
            list.push(e);
        }
        for (const e of old) {
            if (list.indexOf(e) < 0)
                e.destroy();
        }
        list.sort((a, b) => b.strength - a.strength);
        networks = list;
    }
    // A scan is running.
    readonly property bool scanning: wifiDevice !== null && wifiDevice.scannerEnabled

    // The entry of the connected Wi-Fi network, or null.
    readonly property var connectedEntry: {
        for (const e of networks) {
            if (e.connected)
                return e;
        }
        return null;
    }

    function setWifiEnabled(value: bool): void {
        if (hasWifi)
            Networking.wifiEnabled = value;
    }
    function toggleWifi(): void {
        setWifiEnabled(!wifiEnabled);
    }
    // Start scanning. Scanning continues until stopScan(); the Wi-Fi list
    // calls scan() when it opens and stopScan() when it closes. If Wi-Fi is
    // off, the request is kept and scanning starts when it is turned on.
    function scan(): void {
        scanRequests += 1;
        applyScan();
    }
    // Open scan() calls minus stopScan() calls; scanning while > 0. Starts starts as soon as Wi-Fi
    // is on and a device exists.
    property int scanRequests: 0
    readonly property bool wantScan: scanRequests > 0
    onWifiEnabledChanged: applyScan()
    onWifiDeviceChanged: applyScan()
    function applyScan(): void {
        if (wifiDevice !== null && wantScan && wifiEnabled)
            wifiDevice.scannerEnabled = true;
    }
    // Stop scanning (no background polling).
    function stopScan(): void {
        scanRequests = Math.max(0, scanRequests - 1);
        if (wifiDevice !== null && scanRequests === 0)
            wifiDevice.scannerEnabled = false;
    }
    // Connect to a network entry; `password` is "" for known/open networks.
    function connectTo(entry, password: string): void {
        if (!entry || !entry.network)
            return;
        if (password !== "")
            entry.network.connectWithPsk(password);
        else
            entry.network.connect();
    }
    function disconnectWifi(): void {
        if (wifiDevice !== null)
            wifiDevice.disconnect();
    }

    // Dev only (QS_DEBUG=1): `qs ipc call svc-network state` prints the
    // public properties as JSON.
    IpcHandler {
        enabled: Quickshell.env("QS_DEBUG") === "1"
        target: "svc-network"

        function state(): string {
            return JSON.stringify({
                connected: root.connected,
                wired: root.wired,
                hasWifi: root.hasWifi,
                wifiEnabled: root.wifiEnabled,
                wifiConnected: root.wifiConnected,
                ssid: root.ssid,
                strength: root.strength,
                networks: root.networks.map(e => ({
                            name: e.name,
                            strength: e.strength,
                            secured: e.secured,
                            connected: e.connected,
                            known: e.known
                        })),
                scanning: root.scanning,
                devices: root.devices.map(d => d.name + ":" + DeviceType.toString(d.type) + ":" + d.connected)
            });
        }
    }
}
