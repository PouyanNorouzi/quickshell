import QtQuick
import qs.config
import qs.services
import qs.components

// The toggle tiles in a 2-column grid. Each tile only calls its service;
// the tiles follow the services (never remembered state).
Grid {
    id: root

    readonly property real tileWidth: (width - spacing) / 2

    columns: 2
    spacing: Theme.size.spacing

    // Hidden entirely on a machine without a Wi-Fi device.
    Tile {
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
        width: root.tileWidth
        icon: Bluetooth.enabled ? Theme.icons.bluetooth : Theme.icons.bluetoothOff
        label: "Bluetooth"
        sublabel: Bluetooth.connectedName !== "" ? Bluetooth.connectedName : Bluetooth.connectedCount > 1 ? Bluetooth.connectedCount + " devices" : ""
        enabled: Bluetooth.available
        checked: Bluetooth.enabled
        shortcut: "B"
        showHint: Panels.altHeld
        onActivated: Bluetooth.toggle()
    }
    Tile {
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
