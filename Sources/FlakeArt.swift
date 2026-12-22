import CoreGraphics

/// Pictures of single flakes, drawn at several times their usual size so large ones stay sharp.
enum FlakeArt {
    static let pixelsPerPoint: CGFloat = 4
    static let size: CGFloat = 32

    static let soft = [
        draw { $0.addPuff(at: .zero, radius: 1, opacity: 1) }
    ]

    static let fluffy = (0 ..< 5).map(clump)

    static let crystals = [
        crystal(branches: [(0.45, 0.26), (0.68, 0.18)]),
        crystal(branches: [(0.35, 0.18), (0.55, 0.3), (0.76, 0.14)], plateRadius: 0.2),
        crystal(branches: [(0.6, 0.28)], plateRadius: 0.3),
    ]

    static let pixel = [
        ["..#..",
         ".###.",
         "#####",
         ".###.",
         "..#.."],
        ["#.#.#",
         ".###.",
         "#####",
         ".###.",
         "#.#.#"],
        [".....",
         ".###.",
         ".###.",
         ".###.",
         "....."],
    ].map(pixelArt)

    /// Runs `drawing` in a square from -1 to 1 on both axes.
    private static func draw(_ drawing: (CGContext) -> Void) -> CGImage {
        let side = size * pixelsPerPoint
        let context = CGContext.bitmap(width: Int(side), height: Int(side))
        let rimVisibleOnWhite = CGColor(red: 0.2, green: 0.34, blue: 0.56, alpha: 0.6)
        context.setShadow(offset: .zero, blur: 9, color: rimVisibleOnWhite)
        context.translateBy(x: side / 2, y: side / 2)
        context.scaleBy(x: 56, y: 56)
        context.beginTransparencyLayer(auxiliaryInfo: nil)
        drawing(context)
        context.endTransparencyLayer()
        return context.makeImage()!
    }

    private static func clump(variant: Int) -> CGImage {
        let tufts = 13
        let goldenAngle: CGFloat = 2.4
        return draw { context in
            for tuft in 0 ..< tufts {
                let angle = CGFloat(tuft) * goldenAngle + CGFloat(variant) * 1.3
                let wobble = 0.5 + 0.5 * sin(CGFloat(tuft * (variant + 3)) * 1.7)
                let distance = 0.62 * (CGFloat(tuft) / CGFloat(tufts - 1)).squareRoot() * (0.6 + 0.4 * wobble)
                context.addPuff(at: CGPoint(x: cos(angle) * distance * 1.1, y: sin(angle) * distance * 0.85),
                                radius: 0.22 + 0.16 * wobble, opacity: 0.95)
            }
        }
    }

    private static func crystal(branches: [(distance: CGFloat, length: CGFloat)],
                                plateRadius: CGFloat = 0) -> CGImage {
        let lines = CGMutablePath()
        let sixth = CGFloat.pi / 3
        for arm in 0 ..< 6 {
            let rotation = CGAffineTransform(rotationAngle: CGFloat(arm) * sixth)
            lines.move(to: .zero, transform: rotation)
            lines.addLine(to: CGPoint(x: 0.88, y: 0), transform: rotation)
            for branch in branches {
                for side in [-sixth, sixth] {
                    let tip = CGPoint(x: branch.distance + branch.length * cos(side), y: branch.length * sin(side))
                    lines.move(to: CGPoint(x: branch.distance, y: 0), transform: rotation)
                    lines.addLine(to: tip, transform: rotation)
                }
            }
        }
        if plateRadius > 0 {
            lines.addLines(between: (0 ... 6).map {
                CGPoint(x: cos(CGFloat($0) * sixth) * plateRadius, y: sin(CGFloat($0) * sixth) * plateRadius)
            })
        }

        let edgeVisibleOnWhite = CGColor(red: 0.62, green: 0.76, blue: 0.95, alpha: 0.55)
        return draw { context in
            context.setLineCap(.round)
            context.setLineJoin(.round)
            for (width, color) in [(0.2, edgeVisibleOnWhite), (0.115, .solidWhite)] {
                context.setLineWidth(width)
                context.setStrokeColor(color)
                context.addPath(lines)
                context.strokePath()
            }
        }
    }

    private static func pixelArt(rows: [String]) -> CGImage {
        let block: CGFloat = 0.375
        let shaded = CGColor(red: 0.8, green: 0.89, blue: 1, alpha: 1)
        return draw { context in
            context.setShouldAntialias(false)
            for (row, blocks) in rows.enumerated() {
                context.setFillColor(row >= 3 ? shaded : .solidWhite)
                for (column, mark) in blocks.enumerated() where mark == "#" {
                    context.fill(CGRect(x: (CGFloat(column) - 2.5) * block, y: (1.5 - CGFloat(row)) * block,
                                        width: block, height: block))
                }
            }
        }
    }
}

private extension CGContext {
    func addPuff(at center: CGPoint, radius: CGFloat, opacity: CGFloat) {
        let colors = [CGColor(red: 1, green: 1, blue: 1, alpha: opacity),
                      CGColor(red: 0.93, green: 0.96, blue: 1, alpha: 0.9 * opacity),
                      CGColor(red: 0.85, green: 0.91, blue: 1, alpha: 0)]
        fillCircle(center: center, radius: radius, with: .through(colors, at: [0, 0.5, 1]))
    }
}
