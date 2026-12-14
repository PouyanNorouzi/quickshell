pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import qs.modules.bar
import qs.modules.calendar
import qs.modules.controlcenter
import qs.modules.launcher
import qs.modules.notifications
import qs.modules.osd
import qs.modules.popouts
import qs.modules.power

// The full-screen, transparent overlay of one screen. It draws the frame, the
// bar and every surface as one shape in the frame colour, and owns the input
// mask, the motion and keyboard focus. It reserves no space (ReservedSpace
// does that).
//
// Input: with no panel open, the mask covers only the frame, the bar and
// shown toasts/OSD; clicks anywhere else reach the windows below. While a
// panel is open (on any screen) the mask covers the whole screen on every
// screen, and a press outside the panel closes it. That press is consumed:
// it does not reach the window under it.
//
// Keyboard: no focus unless a panel is open on this screen. Opened by a
// keybind (IPC) or needing typing (`needsKeyboard` on the module) =>
// Exclusive. Opened by mouse => OnDemand (the panel gets focus once clicked;
// Esc works from then on). Esc closes the panel.
PanelWindow {
    id: root

    // Real monitor name this screen acts as ("DP-1", "HDMI-A-1", ...).
    required property string role
    required property bool compact
    required property int barHeight
    // A fullscreen window covers this screen and it is the focused one:
    // toasts and the OSD are drawn by FullscreenSurface instead, so the
    // attached copies here are suspended (one live copy of each module).
    property bool fullscreenHere: false

    readonly property bool panelHere: Panels.anyOpen && Panels.screen === screen
    readonly property bool isFocusedScreen: Screens.focused === screen
    readonly property list<AttachedPanel> panels: [controlCenter, calendar, power, launcher, mixer, wifi, media, tray]
    readonly property bool needsKeyboard: panels.some(p => p.open && p.module?.needsKeyboard === true)

    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    exclusionMode: ExclusionMode.Ignore
    color: Theme.transparent

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "qs-frame"
    WlrLayershell.keyboardFocus: {
        if (!panelHere)
            return WlrKeyboardFocus.None;
        if (Panels.byKeyboard || needsKeyboard)
            return WlrKeyboardFocus.Exclusive;
        return WlrKeyboardFocus.OnDemand;
    }

    mask: Region {
        // Whole screen while any panel is open (click outside closes it).
        Region {
            width: Panels.anyOpen ? root.width : 0
            height: Panels.anyOpen ? root.height : 0
        }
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
        Region {
            item: toasts.hitArea
        }
        Region {
            item: osd.hitArea
        }
        Region {
            item: (debugSurfaces.item as DebugSurfaces)?.hitTop ?? null
        }
        Region {
            item: (debugSurfaces.item as DebugSurfaces)?.hitCorner ?? null
        }
        Region {
            item: (debugSurfaces.item as DebugSurfaces)?.hitRight ?? null
        }
        Region {
            item: (debugSurfaces.item as DebugSurfaces)?.hitBottom ?? null
        }
        Region {
            item: (debugSurfaces.item as DebugSurfaces)?.hitLeft ?? null
        }
    }

    // Keep awake: the inhibitor needs a window, so the host owns it.
    IdleInhibitor {
        window: root
        enabled: KeepAwake.active
    }

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: Panels.close()
        // Keycap hints while Alt is held (Panels.altHeld). Not accepted, so
        // modules still see the key.
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Alt)
                Panels.altHeld = true;
            event.accepted = false;
        }
        Keys.onReleased: event => {
            if (event.key === Qt.Key_Alt)
                Panels.altHeld = false;
            event.accepted = false;
        }

        // Click outside the open panel closes it.
        MouseArea {
            anchors.fill: parent
            enabled: Panels.anyOpen
            acceptedButtons: Qt.AllButtons
            onPressed: Panels.close()
        }

        FrameShape {
            id: frame
            anchors.fill: parent
            barHeight: root.barHeight
        }

        // Panels (one open at a time, see Panels).
        AttachedPanel {
            id: calendar
            edge: "top"
            barHeight: root.barHeight
            open: Panels.isOpen("calendar", root.screen)
            content: Component {
                Calendar {
                    screen: root.screen
                    maxWidth: calendar.maxWidth
                    maxHeight: calendar.maxHeight
                }
            }
        }
        AttachedPanel {
            id: power
            edge: "top"
            barHeight: root.barHeight
            open: Panels.isOpen("power", root.screen)
            content: Component {
                PowerMenu {
                    screen: root.screen
                    maxWidth: power.maxWidth
                    maxHeight: power.maxHeight
                }
            }
        }
        AttachedPanel {
            id: controlCenter
            edge: "topRight"
            barHeight: root.barHeight
            open: Panels.isOpen("controlcenter", root.screen)
            content: Component {
                ControlCenter {
                    screen: root.screen
                    maxWidth: controlCenter.maxWidth
                    maxHeight: controlCenter.maxHeight
                }
            }
        }
        AttachedPanel {
            id: launcher
            edge: "bottom"
            barHeight: root.barHeight
            open: Panels.isOpen("launcher", root.screen)
            content: Component {
                Launcher {
                    screen: root.screen
                    maxWidth: launcher.maxWidth
                    maxHeight: launcher.maxHeight
                }
            }
        }

        // Popouts under the bar module that opened them.
        AttachedPanel {
            id: mixer
            edge: "top"
            align: "anchor"
            anchorPos: Panels.anchorX
            barHeight: root.barHeight
            open: Panels.isOpen("mixer", root.screen)
            content: Component {
                Mixer {
                    screen: root.screen
                    maxWidth: mixer.maxWidth
                    maxHeight: mixer.maxHeight
                }
            }
        }
        AttachedPanel {
            id: wifi
            edge: "top"
            align: "anchor"
            anchorPos: Panels.anchorX
            barHeight: root.barHeight
            open: Panels.isOpen("wifi", root.screen)
            content: Component {
                WifiList {
                    screen: root.screen
                    maxWidth: wifi.maxWidth
                    maxHeight: wifi.maxHeight
                }
            }
        }
        AttachedPanel {
            id: media
            edge: "top"
            align: "anchor"
            anchorPos: Panels.anchorX
            barHeight: root.barHeight
            open: Panels.isOpen("media", root.screen)
            content: Component {
                MediaCard {
                    screen: root.screen
                    maxWidth: media.maxWidth
                    maxHeight: media.maxHeight
                }
            }
        }
        AttachedPanel {
            id: tray
            edge: "top"
            align: "anchor"
            anchorPos: Panels.anchorX
            barHeight: root.barHeight
            open: Panels.isOpen("tray", root.screen)
            content: Component {
                TrayMenu {
                    screen: root.screen
                    maxWidth: tray.maxWidth
                    maxHeight: tray.maxHeight
                }
            }
        }

        // Toasts and OSD: on the focused screen only; the module decides
        // when (wantShown). They coexist with an open panel.
        AttachedPanel {
            id: toasts
            edge: "right"
            align: "end"
            motion: "slide"
            openDuration: Theme.anim.toast
            closeDuration: Theme.anim.toast
            takesFocus: false
            animateResize: false
            suspended: root.fullscreenHere
            keepLoaded: root.isFocusedScreen
            barHeight: root.barHeight
            open: root.isFocusedScreen && !root.fullscreenHere && (Panels.demo || toasts.module?.wantShown === true)
            content: Component {
                Toasts {
                    screen: root.screen
                    maxWidth: toasts.maxWidth
                    maxHeight: toasts.maxHeight
                }
            }
        }
        AttachedPanel {
            id: osd
            edge: "left"
            motion: "slide"
            openDuration: Theme.anim.osdSlide
            closeDuration: Theme.anim.osdSlide
            takesFocus: false
            suspended: root.fullscreenHere
            keepLoaded: root.isFocusedScreen
            barHeight: root.barHeight
            open: root.isFocusedScreen && !root.fullscreenHere && (Panels.demo || osd.module?.wantShown === true)
            content: Component {
                Osd {
                    screen: root.screen
                    maxWidth: osd.maxWidth
                    maxHeight: osd.maxHeight
                }
            }
        }

        // Dev only (QS_DEBUG=1): test surfaces on each edge.
        Loader {
            id: debugSurfaces
            anchors.fill: parent
            active: Panels.debugEnabled
            sourceComponent: DebugSurfaces {
                barHeight: root.barHeight
            }
        }

        // The bar, on top of the frame strip and of panel backgrounds.
        Loader {
            width: parent.width
            height: root.barHeight
            sourceComponent: root.compact ? compactBar : fullBar
        }
    }

    Component {
        id: fullBar

        Bar {
            screen: root.screen
            role: root.role
        }
    }
    Component {
        id: compactBar

        CompactBar {
            screen: root.screen
            role: root.role
        }
    }
}
