pragma Singleton

import QtQuick
import Quickshell

// STUB (wave 2 fills it in from Quickshell.Networking). Wired and Wi-Fi
// state. Every Wi-Fi control (tile, Wi-Fi list, Wi-Fi icon state) is hidden
// while `hasWifi` is false; this PC is wired only today.
//
// Wi-Fi network entries: { name: string, strength: int 0-100, secured: bool,
//   connected: bool, known: bool, network: the Quickshell Network object }
Singleton {
    id: root

    // Any connection is up.
    readonly property bool connected: false
    // A wired device is connected.
    readonly property bool wired: false
    // A Wi-Fi device exists.
    readonly property bool hasWifi: false
    // Wi-Fi radio is on (software switch).
    readonly property bool wifiEnabled: false
    // Connected to a Wi-Fi network.
    readonly property bool wifiConnected: false
    // SSID and signal 0-100 of the connected Wi-Fi network.
    readonly property string ssid: ""
    readonly property int strength: 0
    // Visible Wi-Fi networks, strongest first.
    readonly property var networks: []
    // A scan is running.
    readonly property bool scanning: false

    function setWifiEnabled(value: bool): void {
    }
    function toggleWifi(): void {
    }
    function scan(): void {
    }
    // Connect to a network entry; `password` is "" for known/open networks.
    function connectTo(entry, password: string): void {
    }
    function disconnectWifi(): void {
    }
}
