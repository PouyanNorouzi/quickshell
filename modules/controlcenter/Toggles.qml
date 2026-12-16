import QtQuick
import qs.config
import qs.services
import qs.components

// The toggle tiles in a 2-column grid. Each tile only calls its service;
// the tiles follow the services (never remembered state).
Grid {
    id: root

    readonly property real tileWidth: (width - spacing) / 2
    // The tiles in reading order, for the control center's KeyNav.
    // A split tile's `›` part is its own stop, right after the tile.
    readonly property list<Item> navItems: [networkTile, networkTile.expandItem, bluetoothTile, bluetoothTile.expandItem, dndTile, nightTile, awakeTile, micTile]
    // The network and Bluetooth tiles, to select them again when coming back
    // from their pages.
    readonly property Item networkItem: networkTile
    readonly property Item bluetoothItem: bluetoothTile

    // The network tile asks for the Network page (its `›` part; without a
    // Wi-Fi device also its main part).
    signal networkExpanded
    // The `›` part of the Bluetooth tile was used: open the Bluetooth page.
    signal bluetoothExpanded

    // The tile with this letter shortcut (W B D N K M), or null.
    function tileFor(letter: string): Tile {
        return navItems.find(t => (t as Tile)?.shortcut === letter) as Tile ?? null;
    }

    columns: 2
    spacing: Theme.size.spacing

    // The network tile (design: Control center, Network tile). With a Wi-Fi
    // device it is the Wi-Fi switch; without one (this PC) it shows the wired
    // connection and both parts open the Network page.
    Tile {
        id: networkTile
        width: root.tileWidth
        icon: Network.hasWifi ? (Network.wifiEnabled ? Theme.icons.wifiStrength[Network.wifiConnected ? Math.max(1, Math.min(4, Math.round(Network.strength / 25))) : 0] : Theme.icons.wifiOff) : (Network.wired ? Theme.icons.wired : Theme.icons.disconnected)
        iconWarning: !Network.hasWifi && !Network.wired
        label: Network.hasWifi ? "Wi-Fi" : "Ethernet"
        sublabel: Network.hasWifi ? (Network.wifiEnabled ? (Network.ssid !== "" ? Network.ssid : "Not connected") : "Off") : (Network.wiredName !== "" ? Network.wiredName : "Not connected")
        checked: Network.hasWifi ? Network.wifiEnabled : Network.wired
        // A hardware switch has Wi-Fi off: the main part can't turn it on
        // (the `›` part still opens the page).
        readOnly: Network.hasWifi && Network.wifiHardwareOff
        split: true
        shortcut: "W"
        showHint: Panels.altHeld
        onActivated: {
            if (Network.hasWifi)
                Network.toggleWifi();
            else
                root.networkExpanded();
        }
        onExpanded: root.networkExpanded()
    }
    Tile {
        id: bluetoothTile
        width: root.tileWidth
        icon: Bluetooth.enabled ? Theme.icons.bluetooth : Theme.icons.bluetoothOff
        label: "Bluetooth"
        sublabel: Bluetooth.connectedName !== "" ? Bluetooth.connectedName : Bluetooth.connectedCount > 1 ? Bluetooth.connectedCount + " devices" : ""
        enabled: Bluetooth.available
        checked: Bluetooth.enabled
        split: true
        shortcut: "B"
        showHint: Panels.altHeld
        onActivated: Bluetooth.toggle()
        onExpanded: root.bluetoothExpanded()
    }
    Tile {
        id: dndTile
        width: root.tileWidth
        icon: Notifs.dnd ? Theme.icons.bellOff : Theme.icons.bell
        label: "Do not disturb"
        checked: Notifs.dnd
        shortcut: "D"
        showHint: Panels.altHeld
        onActivated: Notifs.toggleDnd()
    }
    // Night light goes through focus-display only. Read-only while a
    // calendar preset (wind-down, bedtime) drives it.
    Tile {
        id: nightTile
        width: root.tileWidth
        icon: Theme.icons.nightLight
        label: "Night light"
        sublabel: NightLight.hint
        enabled: NightLight.available
        checked: NightLight.active
        readOnly: NightLight.readOnly
        shortcut: "N"
        showHint: Panels.altHeld
        onActivated: NightLight.setOn(!NightLight.active)
    }
    Tile {
        id: awakeTile
        width: root.tileWidth
        icon: Theme.icons.keepAwake
        label: "Keep awake"
        checked: KeepAwake.active
        shortcut: "K"
        showHint: Panels.altHeld
        onActivated: KeepAwake.toggle()
    }
    // No default microphone is normal here (the headset is plugged in
    // only sometimes): the tile is disabled, and wakes up when one appears.
    Tile {
        id: micTile
        width: root.tileWidth
        icon: Audio.micMuted ? Theme.icons.micOff : Theme.icons.mic
        label: "Mute mic"
        sublabel: Audio.source ? "" : "No microphone"
        enabled: Audio.source !== null
        checked: Audio.micMuted
        shortcut: "M"
        showHint: Panels.altHeld
        onActivated: Audio.toggleMicMute()
    }
}
