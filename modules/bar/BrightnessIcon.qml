import QtQuick
import Quickshell
import qs.config
import qs.services

// DDC brightness icon for `monitor`. Enabled only while Brightness knows the
// monitor: then the wheel steps it. Click opens the control center at the
// brightness sliders, enabled or not.
BarPill {
    id: root

    // Screen of the bar this widget is in.
    required property ShellScreen screen
    // Real monitor name (the screen's role), e.g. "DP-1".
    required property string monitor

    readonly property bool enabledNow: Brightness.known(root.monitor)

    buttons: Qt.LeftButton
    onClicked: Panels.toggle("controlcenter", root.screen, {
        section: "brightness"
    })
    onStepped: direction => {
        if (root.enabledNow)
            Brightness.step(root.monitor, direction * Theme.bar.brightnessStep);
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: Theme.icons.brightness
        color: root.enabledNow ? Theme.text : Theme.muted
        font.family: Theme.font.icon
        font.pixelSize: Theme.font.iconSize
    }
}
