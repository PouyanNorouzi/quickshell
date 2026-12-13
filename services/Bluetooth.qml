pragma Singleton

import QtQuick
import Quickshell

// STUB (wave 2 fills it in from Quickshell.Bluetooth). State for the
// Bluetooth tile.
Singleton {
    id: root

    // A Bluetooth adapter exists. The tile is disabled when false.
    readonly property bool available: false
    // The adapter is powered on.
    readonly property bool enabled: false
    // Number of connected devices.
    readonly property int connectedCount: 0
    // Name of the connected device for the tile's sub-label ("" if none or several).
    readonly property string connectedName: ""

    function setEnabled(value: bool): void {
    }
    function toggle(): void {
    }
}
