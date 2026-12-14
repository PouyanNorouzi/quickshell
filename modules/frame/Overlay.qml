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
            item: debugTop.hitArea
        }
        Region {
            item: debugCorner.hitArea
        }
        Region {
            item: debugRight.hitArea
        }
        Region {
            item: debugBottom.hitArea
        }
        Region {
            item: debugLeft.hitArea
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
            keepLoaded: root.isFocusedScreen
            barHeight: root.barHeight
            open: root.isFocusedScreen && (Panels.demo || toasts.module?.wantShown === true)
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
            keepLoaded: root.isFocusedScreen
            barHeight: root.barHeight
            open: root.isFocusedScreen && (Panels.demo || osd.module?.wantShown === true)
            content: Component {
                Osd {
                    screen: root.screen
                    maxWidth: osd.maxWidth
                    maxHeight: osd.maxHeight
                }
            }
        }

        // Dev only: test surfaces on each edge (`qs ipc call debug edges all`).
        AttachedPanel {
            id: debugTop
            edge: "top"
            takesFocus: false
            barHeight: root.barHeight
            open: Panels.debugEdges.includes("top")
            content: Component {
                DebugSurface {
                    label: "top"
                    surfaceWidth: Theme.surface.calendarWidth
                    surfaceHeight: Theme.surface.placeholderHeight
                }
            }
        }
        AttachedPanel {
            id: debugCorner
            edge: "topRight"
            takesFocus: false
            barHeight: root.barHeight
            open: Panels.debugEdges.includes("corner")
            content: Component {
                DebugSurface {
                    label: "corner"
                    surfaceWidth: Theme.size.controlCenterWidth
                    surfaceHeight: Theme.surface.placeholderHeight
                }
            }
        }
        AttachedPanel {
            id: debugRight
            edge: "right"
            takesFocus: false
            barHeight: root.barHeight
            open: Panels.debugEdges.includes("right")
            content: Component {
                DebugSurface {
                    label: "right"
                    surfaceWidth: Theme.surface.toastWidth
                    surfaceHeight: Theme.surface.placeholderHeight
                }
            }
        }
        AttachedPanel {
            id: debugBottom
            edge: "bottom"
            takesFocus: false
            barHeight: root.barHeight
            open: Panels.debugEdges.includes("bottom")
            content: Component {
                DebugSurface {
                    label: "bottom"
                    surfaceWidth: Theme.size.launcherWidth
                    surfaceHeight: Theme.surface.placeholderHeight
                }
            }
        }
        AttachedPanel {
            id: debugLeft
            edge: "left"
            takesFocus: false
            barHeight: root.barHeight
            open: Panels.debugEdges.includes("left")
            content: Component {
                DebugSurface {
                    label: "left"
                    surfaceWidth: Theme.size.osdWidth
                    surfaceHeight: Theme.size.osdHeight
                }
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
