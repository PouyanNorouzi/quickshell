import QtQuick
import qs.config

// The screen frame: the bar strip on top, 6 px strips on the other edges and
// rounded inner corners. Fills its parent (the whole screen).
Item {
    id: root

    required property int barHeight

    readonly property int edge: Theme.size.frame
    readonly property int corner: Theme.size.innerRadius

    // Items the overlay uses for its input mask.
    readonly property Item topStrip: top
    readonly property Item leftStrip: left
    readonly property Item rightStrip: right
    readonly property Item bottomStrip: bottom

    Rectangle {
        id: top
        width: root.width
        height: root.barHeight
        color: Theme.frame
    }
    Rectangle {
        id: left
        width: root.edge
        height: root.height
        color: Theme.frame
    }
    Rectangle {
        id: right
        x: root.width - root.edge
        width: root.edge
        height: root.height
        color: Theme.frame
    }
    Rectangle {
        id: bottom
        y: root.height - root.edge
        width: root.width
        height: root.edge
        color: Theme.frame
    }

    Fillet {
        x: root.edge
        y: root.barHeight
        radius: root.corner
        corner: "topLeft"
    }
    Fillet {
        x: root.width - root.edge - root.corner
        y: root.barHeight
        radius: root.corner
        corner: "topRight"
    }
    Fillet {
        x: root.edge
        y: root.height - root.edge - root.corner
        radius: root.corner
        corner: "bottomLeft"
    }
    Fillet {
        x: root.width - root.edge - root.corner
        y: root.height - root.edge - root.corner
        radius: root.corner
        corner: "bottomRight"
    }
}
