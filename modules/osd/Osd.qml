import QtQuick
import Quickshell
import qs.config
import qs.services

// STUB (wave 4b). Vertical OSD pill on the left edge (volume, mic mute,
// brightness once available). Listens to Audio.adjusted and
// Brightness.adjusted, sets `wantShown` and hides after Theme.anim.osdHide.
// Shown on the focused screen only.
Item {
    id: root

    // Screen this surface is on (set by the host).
    required property ShellScreen screen

    // The host shows the surface while this is true.
    readonly property bool wantShown: false

    implicitWidth: Theme.size.osdWidth
    implicitHeight: Theme.size.osdHeight

    Text {
        anchors.centerIn: parent
        text: "OSD"
        color: Theme.text
        font.family: Theme.font.ui
        font.pixelSize: Theme.font.label
    }
}
