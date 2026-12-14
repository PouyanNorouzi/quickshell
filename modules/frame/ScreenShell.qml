import QtQuick
import Quickshell
import qs.config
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
    }
}
