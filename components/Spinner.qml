import QtQuick
import QtQuick.Shapes
import qs.config

// A small spinner: a faint ring with a turning arc. Turns while visible.
Item {
    id: root

    // Colour of the turning arc.
    property color color: Theme.muted

    implicitWidth: Theme.spinnerSize
    implicitHeight: Theme.spinnerSize

    readonly property real ringRadius: (Theme.spinnerSize - Theme.spinnerStroke) / 2

    Item {
        id: wheel
        anchors.fill: parent

        RotationAnimator on rotation {
            from: 0
            to: 360
            duration: Theme.spinnerMs
            loops: Animation.Infinite
            running: root.visible
        }
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: Theme.track
                strokeWidth: Theme.spinnerStroke
                fillColor: Theme.transparent
                PathAngleArc {
                    centerX: root.width / 2
                    centerY: root.height / 2
                    radiusX: root.ringRadius
                    radiusY: root.ringRadius
                    startAngle: 0
                    sweepAngle: 360
                }
            }
            ShapePath {
                strokeColor: root.color
                strokeWidth: Theme.spinnerStroke
                fillColor: Theme.transparent
                capStyle: ShapePath.RoundCap
                PathAngleArc {
                    centerX: root.width / 2
                    centerY: root.height / 2
                    radiusX: root.ringRadius
                    radiusY: root.ringRadius
                    startAngle: Theme.spinnerStartAngle
                    sweepAngle: Theme.spinnerSweepAngle
                }
            }
        }
    }
}
