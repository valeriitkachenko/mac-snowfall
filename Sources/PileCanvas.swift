import QuartzCore

/// Holds every flake of a pile as painted, and renders them as shaded snow.
final class PileCanvas {
    static let pixelsPerPoint: CGFloat = 2
    private static let marginForShadow: CGFloat = 4
    private static let maxSnowHeight: CGFloat = 26

    let width: CGFloat
    private let context: CGContext

    init(width: CGFloat) {
        self.width = width
        context = Self.makeContext(width: width)
    }

    /// Relative to the left end of the surface the snow lies on.
    var frame: CGRect {
        CGRect(x: -Self.marginForShadow, y: -Self.marginForShadow,
               width: CGFloat(context.width) / Self.pixelsPerPoint,
               height: CGFloat(context.height) / Self.pixelsPerPoint)
    }

    func resized(to newWidth: CGFloat) -> PileCanvas {
        let copy = PileCanvas(width: newWidth)
        copy.context.draw(context.makeImage()!, in: frame)
        return copy
    }

    func paintFlake(at center: CGPoint, halfWidth: CGFloat, halfHeight: CGFloat) {
        let roomForSoftRim: CGFloat = 1.5
        context.saveGState()
        context.translateBy(x: center.x, y: center.y)
        context.rotate(by: .random(in: -0.4 ... 0.4))
        context.draw(Self.flakes.randomElement()!,
                     in: CGRect(x: -halfWidth * roomForSoftRim, y: -halfHeight * roomForSoftRim,
                                width: 2 * halfWidth * roomForSoftRim, height: 2 * halfHeight * roomForSoftRim))
        context.restoreGState()
    }

    func erase(columns: ClosedRange<Int>, above height: CGFloat = -marginForShadow) {
        context.clear(CGRect(x: CGFloat(columns.lowerBound), y: height,
                             width: CGFloat(columns.count), height: frame.maxY - height))
    }

    /// In the coordinates of a layer with the size of `frame`.
    func maskHiding(columns: ClosedRange<Int>) -> CGPath {
        let start = CGFloat(columns.lowerBound), end = CGFloat(columns.upperBound)
        let path = CGMutablePath()
        path.addRect(CGRect(x: 0, y: 0, width: start + Self.marginForShadow, height: frame.height))
        path.addRect(CGRect(x: end + 1 + Self.marginForShadow, y: 0,
                            width: max(0, width - end), height: frame.height))
        return path
    }

    // MARK: Rendering

    func render(heights: [CGFloat], maxDepth: CGFloat) -> CGImage {
        let flakes = context.makeImage()!
        let output = Self.makeContext(width: width)
        output.draw(flakes, in: frame)
        fillGaps(under: heights, in: output)
        tintDeepSnow(maxDepth: maxDepth, in: output)
        addShadowVisibleOnWhite(of: flakes, in: output)
        return output.makeImage()!
    }

    private func fillGaps(under heights: [CGFloat], in output: CGContext) {
        let packedSnow = CGMutablePath()
        packedSnow.move(to: .zero)
        for column in heights.indices {
            let nearby = max(0, column - 2) ... min(heights.count - 1, column + 2)
            let belowFluffyEdge = max(0, heights[nearby].min()! - 0.3)
            packedSnow.addLine(to: CGPoint(x: CGFloat(column) + 0.5, y: belowFluffyEdge))
        }
        packedSnow.addLine(to: CGPoint(x: width, y: 0))
        packedSnow.closeSubpath()
        output.setBlendMode(.destinationOver)
        output.setFillColor(CGColor(red: 0.94, green: 0.96, blue: 0.99, alpha: 1))
        output.addPath(packedSnow)
        output.fillPath()
    }

    private func tintDeepSnow(maxDepth: CGFloat, in output: CGContext) {
        let blue = CGColor(red: 0.62, green: 0.74, blue: 0.92, alpha: 0.38)
        output.setBlendMode(.sourceAtop)
        output.drawLinearGradient(.through([blue, blue.transparent], at: [0, 1]),
                                  start: .zero, end: CGPoint(x: 0, y: maxDepth * 0.7),
                                  options: .drawsBeforeStartLocation)
    }

    private func addShadowVisibleOnWhite(of flakes: CGImage, in output: CGContext) {
        output.setBlendMode(.destinationOver)
        output.setShadow(offset: .zero, blur: 2.5 * Self.pixelsPerPoint,
                         color: CGColor(red: 0.18, green: 0.28, blue: 0.45, alpha: 0.5))
        output.draw(flakes, in: frame)
    }

    private static func makeContext(width: CGFloat) -> CGContext {
        let context = CGContext.bitmap(width: Int((width + 2 * marginForShadow) * pixelsPerPoint),
                                       height: Int((maxSnowHeight + 2 * marginForShadow) * pixelsPerPoint))
        context.scaleBy(x: pixelsPerPoint, y: pixelsPerPoint)
        context.translateBy(x: marginForShadow, y: marginForShadow)
        return context
    }

    // MARK: Flake pictures

    private static let flakes = [0, 0.35, 0.7, 1].map(litFromAbove)

    private static func litFromAbove(shade: CGFloat) -> CGImage {
        let context = CGContext.bitmap(width: 24, height: 24)
        let underside = CGColor(red: 0.945 - 0.05 * shade, green: 0.965 - 0.03 * shade, blue: 0.99, alpha: 1)
        context.fillCircle(center: CGPoint(x: 12, y: 12), radius: 12,
                           with: .through([underside, underside, underside.transparent], at: [0, 0.45, 1]))
        context.setBlendMode(.sourceAtop)
        context.fillCircle(center: CGPoint(x: 11, y: 15), radius: 10,
                           with: .through([.solidWhite, CGColor.solidWhite.transparent], at: [0.15, 1]))
        return context.makeImage()!
    }
}
