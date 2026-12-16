import QtQuick
import qs.config
import qs.services
import qs.components

// The toggle tiles in a 2-column grid. Each tile only calls its service;
// the tiles follow the services (never remembered state). The Lock tile is
// always last: an action, never lit; its `›` part opens the power page.
Grid {
    id: root

    readonly property real tileWidth: (width - spacing) / 2
    // The tiles in reading order, for the control center's KeyNav.
    // A split tile's `›` part is its own stop, right after the tile.
    readonly property list<Item> navItems: [wifiTile, bluetoothTile, bluetoothTile.expandItem, dndTile, nightTile, awakeTile, micTile, lockTile, lockTile.expandItem]
    // The Bluetooth tile, to select it again when coming back from its page.
    readonly property Item bluetoothItem: bluetoothTile
    // The Lock tile, to select it again when coming back from the power page.
    readonly property Item lockItem: lockTile

    // The `›` part of the Bluetooth tile was used: open the Bluetooth page.
    signal bluetoothExpanded
    // The `›` part of the Lock tile was used: open the power page.
    signal lockExpanded

    // The tile with this letter shortcut (W B D N K M L), or null.
    function tileFor(letter: string): Tile {
        return navItems.find(t => (t as Tile)?.shortcut === letter) as Tile ?? null;
    }

    columns: 2
    spacing: Theme.size.spacing

    // Hidden entirely on a machine without a Wi-Fi device.
    Tile {
        id: wifiTile
        visible: Network.hasWifi
        width: root.tileWidth
        icon: Network.wifiEnabled ? Theme.icons.wifiStrength[Network.wifiConnected ? Math.max(1, Math.min(4, Math.round(Network.strength / 25))) : 0] : Theme.icons.wifiOff
        label: "Wi-Fi"
        sublabel: Network.wifiEnabled && Network.wifiConnected ? Network.ssid : ""
        checked: Network.wifiEnabled
        shortcut: "W"
        showHint: Panels.altHeld
        onActivated: Network.toggleWifi()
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
    // Locks at once and closes the panel; the power actions that end the
    // session are on the power page behind the `›` part.
    Tile {
        id: lockTile
        width: root.tileWidth
        icon: Theme.powerIcons.lock
        label: "Lock"
        split: true
        expandIcon: Theme.icons.power
        shortcut: "L"
        showHint: Panels.altHeld
        onActivated: {
            Session.run("lock");
            Panels.close();
        }
        onExpanded: root.lockExpanded()
    }
}
