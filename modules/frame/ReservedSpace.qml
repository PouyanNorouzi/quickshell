import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config

// An invisible window that only reserves space along one screen edge, so
// Hyprland tiles windows inside the frame. It draws nothing and takes no
// input (empty mask). The overlay that draws the frame reserves nothing.
PanelWindow {
    id: root

    // "top", "bottom", "left" or "right".
    required property string edge
    // Reserved thickness in px.
    required property int thickness

    anchors.top: edge !== "bottom"
    anchors.bottom: edge !== "top"
    anchors.left: edge !== "right"
    anchors.right: edge !== "left"
    implicitWidth: thickness
    implicitHeight: thickness
    exclusiveZone: thickness
    color: Theme.transparent
    mask: Region {}

    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "qs-reserve"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
}
