import QtQuick
import Quickshell
import qs.config
import qs.services

// An alert-coloured dot while the mic or screen capture is in use. Hover
// (after Theme.bar.tooltipDelay) lists the apps in a card drawn below.
// Does nothing on click, so no hover fill.
Item {
    id: root

    // Screen of the bar this widget is in.
    required property ShellScreen screen

    readonly property string tipText: {
        const lines = [];
        if (Audio.micInUse)
            lines.push("Microphone: " + Audio.micApps.join(", "));
        if (Audio.screenShared)
            lines.push("Screen: " + Audio.screenApps.join(", "));
        return lines.join("\n");
    }

    visible: Audio.micInUse || Audio.screenShared
    implicitWidth: Theme.size.spacing + 2 * Theme.bar.itemPadX
    implicitHeight: Theme.bar.itemHeight

    Rectangle {
        anchors.centerIn: parent
        width: Theme.size.spacing
        height: width
        radius: width / 2
        color: Theme.alert
    }

    HoverHandler {
        id: hover
        onHoveredChanged: {
            if (!hovered)
                tip.shown = false;
        }
    }

    Timer {
        interval: Theme.bar.tooltipDelay
        running: hover.hovered && root.visible
        onTriggered: tip.shown = true
    }

    BarTooltip {
        id: tip
        text: root.tipText
        x: root.width - width
        y: root.height + Theme.size.spacing
    }
}
