import QtQuick
import qs.config
import qs.services
import qs.components

// Volume, microphone and the two brightness sliders. Each slider binds to
// its service and writes back on `moved`.
Column {
    id: root

    // The first brightness slider, for "scroll to brightness".
    readonly property Item brightnessFirst: dpSlider
    // The sliders in order, for the control center's KeyNav (disabled ones
    // are skipped there).
    readonly property list<Item> navItems: [volumeSlider, micSlider, dpSlider, hdmiSlider]
    readonly property list<Item> brightnessSliders: [dpSlider, hdmiSlider]

    // The value as a bare number (0..100), like the mockup.
    function percent(value: real): string {
        return String(Math.round(Math.max(0, value) * 100));
    }

    spacing: Theme.size.spacing

    // Enter/Space on the selected volume or mic slider toggles mute.
    Slider {
        id: volumeSlider
        width: root.width
        icon: Audio.muted ? Theme.icons.volumeMuted : Audio.volume < Theme.volumeLowAt ? Theme.icons.volumeLow : Audio.volume < Theme.volumeMidAt ? Theme.icons.volumeMedium : Theme.icons.volumeHigh
        value: Audio.volume
        valueText: root.percent(Audio.volume)
        enabled: Audio.sink !== null
        onMoved: v => Audio.setVolume(v)
        onActivated: Audio.toggleMute()
    }
    Slider {
        id: micSlider
        width: root.width
        icon: Audio.micMuted ? Theme.icons.micOff : Theme.icons.mic
        value: Audio.micVolume
        valueText: Audio.source ? root.percent(Audio.micVolume) : ""
        enabled: Audio.source !== null
        onMoved: v => Audio.setMicVolume(v)
        onActivated: Audio.toggleMicMute()
    }
    Slider {
        id: dpSlider
        width: root.width
        icon: Theme.icons.brightness
        value: Brightness.level("DP-1")
        valueText: Brightness.known("DP-1") ? root.percent(Brightness.level("DP-1")) : ""
        label: "DP-1"
        enabled: Brightness.known("DP-1")
        onMoved: v => Brightness.setLevel("DP-1", v)
    }
    Slider {
        id: hdmiSlider
        width: root.width
        icon: Theme.icons.brightness
        value: Brightness.level("HDMI-A-1")
        valueText: Brightness.known("HDMI-A-1") ? root.percent(Brightness.level("HDMI-A-1")) : ""
        label: "HDMI"
        enabled: Brightness.known("HDMI-A-1")
        onMoved: v => Brightness.setLevel("HDMI-A-1", v)
    }
}
