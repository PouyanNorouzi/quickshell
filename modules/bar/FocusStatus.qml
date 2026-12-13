import QtQuick
import Quickshell
import qs.config
import qs.services

// STUB (wave 3). Read-only focus status next to the clock (design: Focus):
// locked = lock icon + text, open = muted text, unavailable = hidden,
// "· degraded" = warning icon. Never a toggle.
Item {
    id: root

    // Screen of the bar this widget is in.
    required property ShellScreen screen

    visible: Focus.visible
    implicitWidth: label.implicitWidth
    implicitHeight: label.implicitHeight

    Text {
        id: label
        text: Focus.text
        color: Focus.locked ? Theme.text : Theme.muted
        font.family: Theme.font.ui
        font.pixelSize: Theme.font.bar
    }
}
