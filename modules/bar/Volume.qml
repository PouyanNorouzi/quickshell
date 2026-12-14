import QtQuick
import Quickshell
import qs.config
import qs.services

// Volume icon by level; warning colour while muted. Wheel steps the volume,
// click toggles the mixer popout.
BarPill {
    id: root

    // Screen of the bar this widget is in.
    required property ShellScreen screen

    readonly property string glyph: {
        if (Audio.muted)
            return Theme.icons.volumeMuted;
        if (Audio.volume < 1 / 3)
            return Theme.icons.volumeLow;
        if (Audio.volume < 2 / 3)
            return Theme.icons.volumeMedium;
        return Theme.icons.volumeHigh;
    }

    buttons: Qt.LeftButton
    onClicked: Panels.togglePopout("mixer", root.screen, root, null)
    onStepped: direction => Audio.changeVolume(direction * Theme.bar.volumeStep)

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root.glyph
        color: Audio.muted ? Theme.warning : Theme.text
        font.family: Theme.font.icon
        font.pixelSize: Theme.font.iconSize
    }
}
