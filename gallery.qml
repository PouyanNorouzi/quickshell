import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.components

// Dev-only gallery of the components in each state. Not loaded by shell.qml.
//   tools/run.sh win.qml --headless main
//   tools/snap.sh --tree win.qml --headless main --out <png>
// The tiles, the volume slider and the play button keep their state here, as
// an owner would; clicking and dragging them changes it.
ShellRoot {
    Variants {
        model: Screens.list

        PanelWindow {
            id: win
            required property ShellScreen modelData

            screen: modelData
            anchors.top: true
            anchors.bottom: true
            anchors.left: true
            anchors.right: true
            color: Theme.frame

            property bool keepAwake: false
            property bool nightLight: false
            property bool playing: false
            property real volume: 0.62

            Column {
                id: left
                x: Theme.size.padding * 4
                y: Theme.size.padding * 4
                width: Theme.size.controlCenterWidth
                spacing: Theme.size.padding * 2

                GroupLabel {
                    caption: "Tile"
                }
                Grid {
                    columns: 2
                    spacing: Theme.size.spacing

                    Tile {
                        icon: Theme.icons.wifiStrength[4]
                        label: "Wi-Fi"
                        shortcut: "w"
                        checked: true
                    }
                    Tile {
                        icon: Theme.icons.bluetooth
                        label: "Bluetooth"
                        sublabel: "Headphones"
                        shortcut: "b"
                        showHint: true
                    }
                    Tile {
                        icon: Theme.icons.dnd
                        label: "Do not disturb"
                        shortcut: "d"
                        selected: true
                    }
                    Tile {
                        icon: Theme.icons.nightLight
                        label: "Night light"
                        sublabel: "Following bedtime"
                        shortcut: "n"
                        checked: true
                        readOnly: true
                    }
                    Tile {
                        icon: Theme.icons.keepAwake
                        label: "Keep awake"
                        shortcut: "k"
                        showHint: true
                        checked: win.keepAwake
                        onActivated: win.keepAwake = !win.keepAwake
                    }
                    Tile {
                        icon: Theme.icons.nightLight
                        label: "Night light"
                        shortcut: "n"
                        checked: win.nightLight
                        onActivated: win.nightLight = !win.nightLight
                    }
                    Tile {
                        icon: Theme.icons.micOff
                        label: "Mute mic"
                        sublabel: "No source"
                        shortcut: "m"
                        showHint: true
                        enabled: false
                    }
                    Tile {
                        icon: Theme.icons.wifiOff
                        label: "Wi-Fi"
                        sublabel: "No adapter"
                        enabled: false
                    }
                }

                GroupLabel {
                    caption: "Slider"
                }
                Column {
                    width: parent.width
                    spacing: Theme.size.padding

                    Slider {
                        icon: Theme.icons.volumeHigh
                        value: win.volume
                        valueText: Math.round(win.volume * 100).toString()
                        onMoved: v => win.volume = v
                    }
                    Slider {
                        icon: Theme.icons.volumeMuted
                        value: 0
                        valueText: "0"
                    }
                    Slider {
                        icon: Theme.icons.brightness
                        value: 0.5
                        valueText: "50"
                    }
                    Slider {
                        icon: Theme.icons.brightness
                        value: 1
                        valueText: "100"
                        selected: true
                    }
                    Slider {
                        icon: Theme.icons.mic
                        value: 0.8
                        valueText: "80"
                        selected: true
                    }
                    Slider {
                        icon: Theme.icons.brightness
                        value: 0.56
                        valueText: "56"
                        label: "HDMI"
                        selected: true
                    }
                    Slider {
                        icon: Theme.icons.brightness
                        value: 0.4
                        valueText: "DP-1"
                        enabled: false
                    }
                }

                GroupLabel {
                    caption: "IconButton"
                }
                Row {
                    spacing: Theme.size.spacing

                    IconButton {
                        icon: Theme.icons.previous
                        tooltip: "Previous"
                    }
                    IconButton {
                        icon: win.playing ? Theme.icons.pause : Theme.icons.play
                        tooltip: win.playing ? "Pause" : "Play"
                        checked: win.playing
                        onClicked: win.playing = !win.playing
                    }
                    IconButton {
                        icon: Theme.icons.next
                        tooltip: "Next"
                        enabled: false
                    }
                    IconButton {
                        icon: Theme.icons.bell
                        tooltip: "Notifications"
                        selected: true
                    }
                }

                GroupLabel {
                    caption: "Keycap"
                }
                Row {
                    spacing: Theme.size.spacing

                    Keycap {
                        letter: "w"
                        shown: true
                    }
                    Keycap {
                        letter: "k"
                        shown: true
                    }
                }
            }

            Column {
                id: right
                x: left.x + left.width + Theme.size.padding * 4
                y: left.y
                width: Theme.size.controlCenterWidth
                spacing: Theme.size.padding * 2

                GroupLabel {
                    caption: "ListRow"
                }
                Column {
                    width: parent.width
                    spacing: Theme.size.spacing

                    ListRow {
                        width: parent.width
                        icon: Theme.icons.bell
                        title: "Discord"
                        subtitle: "Sam: pushed the fix, can you check?"
                        trailing: "4m"
                        dismissable: true
                        onDismissRequested: visible = false
                    }
                    ListRow {
                        width: parent.width
                        image: Qt.resolvedUrl("refs/frame-1440x810.png")
                        title: "Firefox"
                        subtitle: "Download complete"
                        trailing: "now"
                        dismissable: true
                        onDismissRequested: visible = false
                    }
                    ListRow {
                        width: parent.width
                        icon: Theme.icons.search
                        title: "Firefox"
                        subtitle: "Web browser"
                        highlighted: true
                    }
                    ListRow {
                        width: parent.width
                        icon: Theme.icons.lock
                        title: "Lock"
                        selected: true
                    }
                    ListRow {
                        width: parent.width
                        icon: Theme.icons.logout
                        title: "Log out"
                        subtitle: "Ends the session"
                        enabled: false
                    }
                    ListRow {
                        width: parent.width
                        title: "Title only, no icon"
                        trailing: "Connected"
                    }
                    ListRow {
                        width: parent.width
                        icon: Theme.icons.wired
                        title: "A very long title that keeps going well past the end of the row and has to be elided"
                        subtitle: "A subtitle that is also far too long for one line, so it is cut off with an ellipsis at the end"
                        trailing: "12:34"
                        dismissable: true
                    }
                }
            }
        }
    }

    // Small uppercase caption above each group.
    component GroupLabel: Text {
        property string caption: ""
        text: caption.toUpperCase()
        color: Theme.muted
        font.family: Theme.font.ui
        font.weight: Theme.font.medium
        font.pixelSize: Theme.font.label
    }
}
