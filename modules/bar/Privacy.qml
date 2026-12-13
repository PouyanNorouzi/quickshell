import QtQuick
import Quickshell
import qs.config
import qs.services

// STUB (wave 3). An alert-coloured dot while the mic or screen capture is
// in use (Audio.micInUse / screenShared); hover lists the apps.
Item {
    id: root

    // Screen of the bar this widget is in.
    required property ShellScreen screen

    visible: Audio.micInUse || Audio.screenShared
    implicitWidth: Theme.size.spacing
    implicitHeight: Theme.size.spacing

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: Theme.alert
    }
}
