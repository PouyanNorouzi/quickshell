pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.modules.notifications
import qs.modules.osd
import qs.services

// Everything the shell puts on one screen: four invisible windows that
// reserve the frame's space, and the overlay that draws the frame, the bar
// and every surface.
Scope {
    id: root

    // Set by the Variants in shell.qml.
    required property ShellScreen modelData

    readonly property bool compact: Screens.isCompact(modelData)
    readonly property int barHeight: compact ? Theme.size.barCompact : Theme.size.barMain

    // Toasts and the OSD leave the frame while a fullscreen window covers it:
    // the focused screen draws them as standalone cards in their own windows
    // on the Overlay layer (FullscreenSurface), and the overlay suspends its
    // attached copies. Everything else about the screen stays as it is.
    readonly property bool fullscreenHere: Screens.focused === modelData && Screens.hasFullscreen(modelData)

    ReservedSpace {
        screen: root.modelData
        edge: "top"
        thickness: root.barHeight
    }
    ReservedSpace {
        screen: root.modelData
        edge: "left"
        thickness: Theme.size.frame
    }
    ReservedSpace {
        screen: root.modelData
        edge: "right"
        thickness: Theme.size.frame
    }
    ReservedSpace {
        screen: root.modelData
        edge: "bottom"
        thickness: Theme.size.frame
    }

    Overlay {
        screen: root.modelData
        role: Screens.roleOf(root.modelData)
        compact: root.compact
        barHeight: root.barHeight
        fullscreenHere: root.fullscreenHere
    }

    FullscreenSurface {
        id: fsToasts
        screen: root.modelData
        edge: "right"
        align: "end"
        barHeight: root.barHeight
        active: root.fullscreenHere
        openDuration: Theme.anim.toast
        animateResize: false
        content: Component {
            Toasts {
                screen: root.modelData
                maxWidth: fsToasts.panel.maxWidth
                maxHeight: fsToasts.panel.maxHeight
            }
        }
    }
    FullscreenSurface {
        id: fsOsd
        screen: root.modelData
        edge: "left"
        align: "center"
        barHeight: root.barHeight
        active: root.fullscreenHere
        openDuration: Theme.anim.osdSlide
        content: Component {
            Osd {
                screen: root.modelData
                maxWidth: fsOsd.panel.maxWidth
                maxHeight: fsOsd.panel.maxHeight
            }
        }
    }
}
