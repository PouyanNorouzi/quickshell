import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

// Toasts or the OSD over a fullscreen window: the same module content as the
// attached surface, in a window of its own on the Overlay layer (above
// fullscreen windows), drawn as a standalone rounded card. It is a narrow,
// full-height, transparent strip at the screen edge so the card ends up where
// the attached surface would be; the input mask covers only the card, the
// window never takes keyboard focus and reserves no space. The window is only
// mapped while the card is visible (a mapped overlay surface above a
// fullscreen window stops direct scanout).
//
// Only one copy of the content is alive: the host suspends its attached twin
// while `active` is true, and this one is suspended while it is false.
PanelWindow {
    id: root

    // "right" (toasts) or "left" (OSD); same meaning as AttachedPanel.edge.
    required property string edge
    required property string align
    required property int barHeight
    // The surface is drawn here (the screen has a fullscreen window and it is
    // the focused screen).
    required property bool active
    // The module decides when it shows (wantShown), like the attached twin.
    property int openDuration: Theme.anim.panelOpen
    property bool animateResize: true
    property Component content

    // The screen untyped (qmllint does not know ShellScreen.width/height).
    readonly property var info: screen
    // The surface and its loaded module (the content needs the panel's
    // maxWidth/maxHeight).
    readonly property AttachedPanel panel: attached
    readonly property var module: attached.module

    anchors.top: true
    anchors.bottom: true
    anchors.left: edge === "left"
    anchors.right: edge === "right"
    // A fraction of the screen: room for the card and the host's distance
    // rules (AttachedPanel.maxWidth), nothing else.
    implicitWidth: Math.round((info ? info.width : 0) / Theme.fullscreenHost.stripDivisor)
    exclusionMode: ExclusionMode.Ignore
    color: Theme.transparent
    visible: active && attached.shown

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "qs-frame-fullscreen"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    mask: Region {
        item: attached.hitArea
    }

    // Own size, so the layout does not depend on the window being mapped.
    Item {
        width: root.implicitWidth
        height: root.info ? root.info.height : 0

        AttachedPanel {
            id: attached
            edge: root.edge
            align: root.align
            motion: "slide"
            standalone: true
            openDuration: root.openDuration
            closeDuration: root.openDuration
            animateResize: root.animateResize
            takesFocus: false
            keepLoaded: true
            suspended: !root.active
            barHeight: root.barHeight
            open: root.active && (Panels.demo || attached.module?.wantShown === true)
            content: root.content
        }
    }
}
