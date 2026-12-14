pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth as QsBt

// State for the Bluetooth tile, from Quickshell.Bluetooth (BlueZ).
Singleton {
    id: root

    // The Quickshell Bluetooth singleton, untyped: qmllint cannot resolve
    // the BluetoothAdapter type of its defaultAdapter.
    readonly property var bt: QsBt.Bluetooth

    // Items of a Quickshell object model (untyped for qmllint).
    function valuesOf(model: var): var {
        return model.values;
    }

    // The default adapter, or null.
    readonly property var adapter: root.bt.defaultAdapter
    // Connected devices of the default adapter.
    readonly property var connectedDevices: {
        const out = [];
        if (adapter === null)
            return out;
        for (const d of valuesOf(adapter.devices)) {
            if (d.connected)
                out.push(d);
        }
        return out;
    }

    // A Bluetooth adapter exists. The tile is disabled when false.
    readonly property bool available: adapter !== null
    // The adapter is powered on.
    readonly property bool enabled: adapter !== null && adapter.enabled
    // Number of connected devices.
    readonly property int connectedCount: connectedDevices.length
    // Name of the connected device for the tile's sub-label ("" if none or several).
    readonly property string connectedName: connectedDevices.length === 1 ? (connectedDevices[0].name || connectedDevices[0].deviceName) : ""

    function setEnabled(value: bool): void {
        if (adapter !== null)
            adapter.enabled = value;
    }
    function toggle(): void {
        setEnabled(!enabled);
    }

    // Dev only (QS_DEBUG=1): `qs ipc call svc-bluetooth state` prints the
    // public properties as JSON.
    IpcHandler {
        enabled: Quickshell.env("QS_DEBUG") === "1"
        target: "svc-bluetooth"

        function state(): string {
            return JSON.stringify({
                available: root.available,
                enabled: root.enabled,
                connectedCount: root.connectedCount,
                connectedName: root.connectedName,
                adapter: root.adapter ? root.adapter.name : ""
            });
        }
    }
}
