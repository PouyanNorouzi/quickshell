pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.services

// Dev only: test surfaces on each frame edge, for screenshots of the
// fillets. Loaded by the overlay only when QS_DEBUG=1; opened with
// `qs ipc call debug edges top,corner,right,bottom,left` (or all/none).
Item {
    id: root

    required property int barHeight

    // Hit areas for the overlay's input mask.
    readonly property Item hitTop: debugTop.hitArea
    readonly property Item hitCorner: debugCorner.hitArea
    readonly property Item hitRight: debugRight.hitArea
    readonly property Item hitBottom: debugBottom.hitArea
    readonly property Item hitLeft: debugLeft.hitArea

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
}
