import QtQuick
import Quickshell
import qs.config
import qs.services

// STUB (wave 4b). Vertical OSD pill on the left edge (volume, mic mute,
// brightness once available). Only renders OsdState (kind, value, muted,
// monitor); the service owns visibility and the hide timer. Shown on the
// focused screen only.
Item {
    id: root

    // Screen this surface is on (set by the host).
    required property ShellScreen screen
    // Most space the host can give this surface (px). If the content is
    // bigger, the host clips it: keep implicit size within these and scroll.
    required property int maxWidth
    required property int maxHeight

    // The host shows the surface while this is true.
    readonly property bool wantShown: OsdState.shown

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
