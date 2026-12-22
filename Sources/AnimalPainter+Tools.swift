import CoreGraphics

extension AnimalPainter {
    static let outlineWidth: CGFloat = 0.9

    // MARK: Shapes

    func at(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

    func shape(_ build: (CGMutablePath) -> Void) -> CGPath {
        let path = CGMutablePath()
        build(path)
        return path
    }

    func ellipse(_ centerX: CGFloat, _ centerY: CGFloat, _ radiusX: CGFloat, _ radiusY: CGFloat,
                 angle: CGFloat = 0) -> CGPath {
        var placement = CGAffineTransform(translationX: centerX, y: centerY).rotated(by: angle)
        let ellipse = CGRect(x: -radiusX, y: -radiusY, width: radiusX * 2, height: radiusY * 2)
        return CGPath(ellipseIn: ellipse, transform: &placement)
    }

    func line(_ start: CGPoint, _ end: CGPoint) -> CGPath {
        shape {
            $0.move(to: start)
            $0.addLine(to: end)
        }
    }

    func curve(_ start: CGPoint, _ control: CGPoint, _ end: CGPoint) -> CGPath {
        shape {
            $0.move(to: start)
            $0.addQuadCurve(to: end, control: control)
        }
    }

    // MARK: Painting

    func fill(_ shape: CGPath, _ color: CGColor) {
        context.addPath(shape)
        context.setFillColor(color)
        context.fillPath()
    }

    func stroke(_ shape: CGPath, _ width: CGFloat, _ color: CGColor) {
        context.addPath(shape)
        context.setStrokeColor(color)
        context.setLineWidth(width)
        context.strokePath()
    }

    func outline(_ shape: CGPath) {
        stroke(shape, Self.outlineWidth, palette.outline)
    }

    /// Fills with light from the top left and adds an outline.
    func shade(_ shape: CGPath, _ light: CGColor, _ shadow: CGColor, outline: CGColor? = nil) {
        let box = shape.boundingBoxOfPath
        clipped(to: shape) {
            context.drawRadialGradient(
                .through([light, shadow], at: [0.15, 1]),
                startCenter: at(box.midX - box.width * 0.12, box.maxY - box.height * 0.2), startRadius: 0,
                endCenter: at(box.midX, box.midY), endRadius: max(box.width, box.height) * 0.68,
                options: .drawsAfterEndLocation)
        }
        stroke(shape, Self.outlineWidth, outline ?? palette.outline)
    }

    func clipped(to shape: CGPath, _ draw: () -> Void) {
        context.saveGState()
        context.addPath(shape)
        context.clip()
        draw()
        context.restoreGState()
    }

    func rotated(by angle: CGFloat, about pivot: CGPoint, _ draw: () -> Void) {
        context.saveGState()
        context.translateBy(x: pivot.x, y: pivot.y)
        context.rotate(by: angle)
        context.translateBy(x: -pivot.x, y: -pivot.y)
        draw()
        context.restoreGState()
    }
}
