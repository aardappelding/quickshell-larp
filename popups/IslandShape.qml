import QtQuick
import QtQuick.Shapes
import qs.config

// The background of a dynamic island (see Island.qml): the bar item and the
// popup as one outline. The bar draws it in its own layer, so the bar and the
// popup are one translucent surface, blurred once.
Item {
    id: shapeRoot
    required property var src
    anchors.fill: parent
    visible: src.active

    // Stroke: as wide as the bar item's own border would be.
    readonly property real stroke: src.mode === "segments" ? 1 : 2

    // Path corners, inset by half the stroke so the fill and the stroke
    // together cover exactly the shape.
    QtObject {
        id: g
        readonly property real h: shapeRoot.stroke / 2
        readonly property bool solid: shapeRoot.src.solid
        readonly property real yTop: shapeRoot.src.shapeTop + (solid ? 0 : h)
        readonly property real xLeft: shapeRoot.src.shapeLeft + (solid ? 0 : h)
        readonly property real xRight: shapeRoot.src.shapeRight - (solid ? 0 : h)
        readonly property real ySeam: shapeRoot.src.seam - (solid ? 0 : h)
        readonly property real xBody0: shapeRoot.src.bx0 + h
        readonly property real xBody1: Math.max(xBody0, shapeRoot.src.bx1 - h)
        readonly property real yBottom: Math.max(ySeam, shapeRoot.src.seam + shapeRoot.src.bh - h)
        readonly property real rt: Math.max(0, Math.min(shapeRoot.src.topR - h, (xRight - xLeft) / 2))
        readonly property real rl: Math.max(0, shapeRoot.src.itemRL)
        readonly property real rr: Math.max(0, shapeRoot.src.itemRR)
        readonly property real fl: shapeRoot.src.fl
        readonly property real fr: shapeRoot.src.fr
        readonly property real cr: Math.max(0, Math.min(shapeRoot.src.cornerR - h, (yBottom - ySeam) / 2, (xBody1 - xBody0) / 2))
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: Style.panel(Theme.surface)
            strokeColor: "transparent"
            strokeWidth: 0
            startX: g.xRight - g.rt; startY: g.yTop
            PathArc { x: g.xRight; y: g.yTop + g.rt; radiusX: g.rt; radiusY: g.rt; direction: PathArc.Clockwise }
            PathLine { x: g.xRight; y: g.ySeam - g.rr }
            PathArc { x: g.xRight - g.rr; y: g.ySeam; radiusX: g.rr; radiusY: g.rr; direction: PathArc.Clockwise }
            PathLine { x: g.xBody1 + g.fr; y: g.ySeam }
            PathArc { x: g.xBody1; y: g.ySeam + g.fr; radiusX: g.fr; radiusY: g.fr; direction: PathArc.Counterclockwise }
            PathLine { x: g.xBody1; y: g.yBottom - g.cr }
            PathArc { x: g.xBody1 - g.cr; y: g.yBottom; radiusX: g.cr; radiusY: g.cr; direction: PathArc.Clockwise }
            PathLine { x: g.xBody0 + g.cr; y: g.yBottom }
            PathArc { x: g.xBody0; y: g.yBottom - g.cr; radiusX: g.cr; radiusY: g.cr; direction: PathArc.Clockwise }
            PathLine { x: g.xBody0; y: g.ySeam + g.fl }
            PathArc { x: g.xBody0 - g.fl; y: g.ySeam; radiusX: g.fl; radiusY: g.fl; direction: PathArc.Counterclockwise }
            PathLine { x: g.xLeft + g.rl; y: g.ySeam }
            PathArc { x: g.xLeft; y: g.ySeam - g.rl; radiusX: g.rl; radiusY: g.rl; direction: PathArc.Clockwise }
            PathLine { x: g.xLeft; y: g.yTop + g.rt }
            PathArc { x: g.xLeft + g.rt; y: g.yTop; radiusX: g.rt; radiusY: g.rt; direction: PathArc.Clockwise }
            PathLine { x: g.xRight - g.rt; y: g.yTop }
        }
        // Outline all the way round...
        ShapePath {
            fillColor: "transparent"
            strokeColor: g.solid ? "transparent" : Theme.outline
            strokeWidth: shapeRoot.stroke
            joinStyle: ShapePath.RoundJoin
            capStyle: ShapePath.FlatCap
            startX: g.xRight - g.rt; startY: g.yTop
            PathArc { x: g.xRight; y: g.yTop + g.rt; radiusX: g.rt; radiusY: g.rt; direction: PathArc.Clockwise }
            PathLine { x: g.xRight; y: g.ySeam - g.rr }
            PathArc { x: g.xRight - g.rr; y: g.ySeam; radiusX: g.rr; radiusY: g.rr; direction: PathArc.Clockwise }
            PathLine { x: g.xBody1 + g.fr; y: g.ySeam }
            PathArc { x: g.xBody1; y: g.ySeam + g.fr; radiusX: g.fr; radiusY: g.fr; direction: PathArc.Counterclockwise }
            PathLine { x: g.xBody1; y: g.yBottom - g.cr }
            PathArc { x: g.xBody1 - g.cr; y: g.yBottom; radiusX: g.cr; radiusY: g.cr; direction: PathArc.Clockwise }
            PathLine { x: g.xBody0 + g.cr; y: g.yBottom }
            PathArc { x: g.xBody0; y: g.yBottom - g.cr; radiusX: g.cr; radiusY: g.cr; direction: PathArc.Clockwise }
            PathLine { x: g.xBody0; y: g.ySeam + g.fl }
            PathArc { x: g.xBody0 - g.fl; y: g.ySeam; radiusX: g.fl; radiusY: g.fl; direction: PathArc.Counterclockwise }
            PathLine { x: g.xLeft + g.rl; y: g.ySeam }
            PathArc { x: g.xLeft; y: g.ySeam - g.rl; radiusX: g.rl; radiusY: g.rl; direction: PathArc.Clockwise }
            PathLine { x: g.xLeft; y: g.yTop + g.rt }
            PathArc { x: g.xLeft + g.rt; y: g.yTop; radiusX: g.rt; radiusY: g.rt; direction: PathArc.Clockwise }
            PathLine { x: g.xRight - g.rt; y: g.yTop }
        }
        // ...or, under the solid bar, open along the bar's bottom edge.
        ShapePath {
            fillColor: "transparent"
            strokeColor: g.solid ? Theme.outline : "transparent"
            strokeWidth: shapeRoot.stroke
            joinStyle: ShapePath.RoundJoin
            capStyle: ShapePath.FlatCap
            startX: g.xRight - g.rt; startY: g.yTop
            PathArc { x: g.xRight; y: g.yTop + g.rt; radiusX: g.rt; radiusY: g.rt; direction: PathArc.Clockwise }
            PathLine { x: g.xRight; y: g.ySeam - g.rr }
            PathArc { x: g.xRight - g.rr; y: g.ySeam; radiusX: g.rr; radiusY: g.rr; direction: PathArc.Clockwise }
            PathLine { x: g.xBody1 + g.fr; y: g.ySeam }
            PathArc { x: g.xBody1; y: g.ySeam + g.fr; radiusX: g.fr; radiusY: g.fr; direction: PathArc.Counterclockwise }
            PathLine { x: g.xBody1; y: g.yBottom - g.cr }
            PathArc { x: g.xBody1 - g.cr; y: g.yBottom; radiusX: g.cr; radiusY: g.cr; direction: PathArc.Clockwise }
            PathLine { x: g.xBody0 + g.cr; y: g.yBottom }
            PathArc { x: g.xBody0; y: g.yBottom - g.cr; radiusX: g.cr; radiusY: g.cr; direction: PathArc.Clockwise }
            PathLine { x: g.xBody0; y: g.ySeam + g.fl }
            PathArc { x: g.xBody0 - g.fl; y: g.ySeam; radiusX: g.fl; radiusY: g.fl; direction: PathArc.Counterclockwise }
            PathLine { x: g.xLeft + g.rl; y: g.ySeam }
            PathArc { x: g.xLeft; y: g.ySeam - g.rl; radiusX: g.rl; radiusY: g.rl; direction: PathArc.Clockwise }
            PathLine { x: g.xLeft; y: g.yTop + g.rt }
            PathArc { x: g.xLeft + g.rt; y: g.yTop; radiusX: g.rt; radiusY: g.rt; direction: PathArc.Clockwise }
        }
    }
}
