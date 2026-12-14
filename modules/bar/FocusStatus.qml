import QtQuick
import Quickshell
import qs.config
import qs.services

// Read-only focus status next to the clock (design: Focus): locked = lock
// icon + text, open = muted text, unavailable = hidden, degraded = warning
// icon. Never a toggle: no click handler. Hover shows Focus.tooltip.
Item {
    id: root

    // Screen of the bar this widget is in.
    required property ShellScreen screen

    visible: Focus.visible
    implicitWidth: row.implicitWidth
    implicitHeight: Theme.bar.itemHeight

    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.size.spacing

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: Focus.locked
            text: Theme.icons.lock
            color: Focus.degraded ? Theme.warning : Theme.text
            font.family: Theme.font.icon
            font.pixelSize: Theme.font.iconSize
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Focus.text
            color: Focus.locked ? Theme.text : Theme.muted
            font.family: Theme.font.ui
            font.pixelSize: Theme.font.bar
        }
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
        text: Focus.tooltip
        x: (root.width - width) / 2
        y: root.height + Theme.size.spacing
    }
}
