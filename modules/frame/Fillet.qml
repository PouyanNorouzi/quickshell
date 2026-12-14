import QtQuick
import QtQuick.Shapes
import qs.config

// A concave corner piece in the frame colour: an r x r box whose `corner` is
// solid, cut by a quarter circle centred on the opposite corner. Used for the
// inner corners of the frame and for the fillets where a panel meets the
// frame. Pieces only ever touch other frame-coloured pieces on whole pixels,
// so there are no seams.
Shape {
    id: root

    // Which corner of the box is solid: "topLeft", "topRight", "bottomLeft", "bottomRight".
    property string corner: "topLeft"
    property int radius: Theme.size.fillet

    readonly property bool solidLeft: corner === "topLeft" || corner === "bottomLeft"
    readonly property bool solidTop: corner === "topLeft" || corner === "topRight"

    width: radius
    height: radius
    visible: radius > 0
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        fillColor: Theme.frame
        strokeColor: Theme.transparent
        strokeWidth: 0

        // solid corner -> along the horizontal edge -> arc -> back along the vertical edge
        startX: root.solidLeft ? 0 : root.radius
        startY: root.solidTop ? 0 : root.radius

        PathLine {
            x: root.solidLeft ? root.radius : 0
            y: root.solidTop ? 0 : root.radius
        }
        PathArc {
            x: root.solidLeft ? 0 : root.radius
            y: root.solidTop ? root.radius : 0
            radiusX: root.radius
            radiusY: root.radius
            direction: root.solidLeft === root.solidTop ? PathArc.Counterclockwise : PathArc.Clockwise
        }
        PathLine {
            x: root.solidLeft ? 0 : root.radius
            y: root.solidTop ? 0 : root.radius
        }
    }
}
