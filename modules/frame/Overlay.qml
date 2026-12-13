pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

// The full-screen, transparent overlay of one screen. It draws the frame, the
// bar and every surface as one shape in the frame colour. Its input mask
// covers only the frame and what is shown; everything else passes through.
// It reserves no space (see ReservedSpace).
PanelWindow {
    id: root

    // Real monitor name this screen acts as ("DP-1", "HDMI-A-1", ...).
    required property string role
    required property bool compact
    required property int barHeight

    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    exclusionMode: ExclusionMode.Ignore
    color: Theme.transparent

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "qs-frame"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    mask: Region {
        Region {
            item: frame.topStrip
        }
        Region {
            item: frame.leftStrip
        }
        Region {
            item: frame.rightStrip
        }
        Region {
            item: frame.bottomStrip
        }
    }

    FrameShape {
        id: frame
        anchors.fill: parent
        barHeight: root.barHeight
    }
}
