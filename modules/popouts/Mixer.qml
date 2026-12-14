pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.config
import qs.services
import qs.components

// Volume mixer popout under the volume icon: output and input device,
// master volume with mute, one slider per app stream. Reads Audio only.
// Keys: ↑/↓/Tab select a device row or a volume card, Enter/Space makes the
// device the default or toggles mute, ←/→ (Shift: fine) move the volume.
Item {
    id: root

    // Screen this surface is on (set by the host).
    required property ShellScreen screen
    // Most space the host can give this surface (px). Longer content scrolls.
    required property int maxWidth
    required property int maxHeight

    implicitWidth: Math.min(Theme.surface.popoutWidth, maxWidth)
    implicitHeight: Math.min(flick.contentHeight + Theme.size.padding * 2, maxHeight)

    function nodeName(n): string {
        return n ? (n.nickname || n.description || n.name) : "";
    }
    function streamName(n): string {
        const p = n.properties;
        return p["application.name"] || n.description || n.name;
    }
    function streamIcon(n): string {
        const name = n.properties["application.icon-name"] || n.properties["application.process.binary"] || "";
        return name === "" ? "" : Quickshell.iconPath(name, true);
    }
    function volumeGlyph(muted: bool, v: real): string {
        if (muted)
            return Theme.icons.volumeMuted;
        return v < Theme.volumeLowAt ? Theme.icons.volumeLow : v < Theme.volumeMidAt ? Theme.icons.volumeMedium : Theme.icons.volumeHigh;
    }

    // Opened by mouse (popouts always are): nothing selected until a key.
    focus: true
    Keys.onPressed: event => {
        event.accepted = nav.handle(event.key, event.modifiers, event.isAutoRepeat);
    }

    KeyNav {
        id: nav
        flick: flick
        live: Panels.isOpen("mixer", root.screen)
        collect: () => nav.actionable(col.children)
        onKeyFed: (key, modifiers) => nav.handle(key, modifiers, false)
    }

    PwObjectTracker {
        objects: [].concat(Audio.sinks, Audio.sources, Audio.streams).filter(n => n)
    }

    Flickable {
        id: flick
        anchors.fill: parent
        anchors.margins: Theme.size.padding
        contentWidth: width
        contentHeight: col.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: col
            width: flick.width
            spacing: Theme.size.spacing

            SectionLabel {
                text: "Output"
            }
            Repeater {
                model: Audio.sinks
                ListRow {
                    required property var modelData
                    width: col.width
                    icon: Theme.popout.speaker
                    title: root.nodeName(modelData)
                    trailing: highlighted ? "Default" : ""
                    highlighted: Audio.sink === modelData
                    onActivated: Audio.setDefaultSink(modelData)
                }
            }

            SectionLabel {
                text: "Input"
            }
            // No input device is the normal state (headset mic plugged in
            // only sometimes): a quiet disabled row, not an error.
            ListRow {
                visible: Audio.sources.length === 0
                width: col.width
                enabled: false
                icon: Theme.icons.micOff
                title: "No input device"
            }
            Repeater {
                model: Audio.sources
                ListRow {
                    required property var modelData
                    width: col.width
                    icon: Theme.icons.mic
                    title: root.nodeName(modelData)
                    trailing: highlighted ? "Default" : ""
                    highlighted: Audio.source === modelData
                    onActivated: Audio.setDefaultSource(modelData)
                }
            }

            SectionLabel {
                text: "Volume"
            }
            VolumeRow {
                width: col.width
                value: Audio.volume
                glyph: root.volumeGlyph(Audio.muted, Audio.volume)
                glyphColor: Audio.muted ? Theme.warning : Theme.text
                onMoved: v => Audio.setVolume(v)
                onMuteClicked: Audio.toggleMute()
            }

            SectionLabel {
                visible: Audio.streams.length > 0
                text: "Apps"
            }
            Repeater {
                model: Audio.streams
                VolumeRow {
                    required property var modelData
                    width: col.width
                    name: root.streamName(modelData)
                    image: root.streamIcon(modelData)
                    value: modelData.audio ? modelData.audio.volume : 0
                    glyph: root.volumeGlyph(modelData.audio ? modelData.audio.muted : false, value)
                    glyphColor: modelData.audio && modelData.audio.muted ? Theme.warning : Theme.text
                    onMoved: v => Audio.setStreamVolume(modelData, v)
                    onMuteClicked: Audio.toggleStreamMute(modelData)
                }
            }
        }
    }
}
