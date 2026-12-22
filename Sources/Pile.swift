import QuartzCore

/// Snow lying on the ground or on top of a window. It builds up flake by flake: each one
/// lands, rolls to a low spot and is painted where it stops.
final class Pile {
    enum Surface { case ground, window }

    /// Its origin is the left end of the surface.
    let layer = CALayer()
    private let picture = CALayer()
    private let sweptMask = CAShapeLayer()

    private let surface: Surface
    private var canvas: PileCanvas
    /// Snow depth at every point along the surface.
    private(set) var heights: [CGFloat]
    private var flakesDue: CGFloat = 0
    private var sweptSinceRedraw: ClosedRange<Int>?
    private var needsRedraw = false
    private let wavePhases = (0 ..< 4).map { _ in CGFloat.random(in: 0 ..< 2 * .pi) }

    var width: CGFloat { canvas.width }
    var averageDepth: CGFloat { heights.reduce(0, +) / CGFloat(heights.count) }

    var maxDepth: CGFloat {
        didSet {
            guard maxDepth < oldValue else { return }
            trimToLimit()
            redraw()
        }
    }

    /// A hidden pile still gathers snow, but is not drawn until it shows.
    var isShown = true {
        didSet { if isShown && needsRedraw { redraw() } }
    }

    init(width: CGFloat, on surface: Surface) {
        self.surface = surface
        maxDepth = surface == .window ? 8 : 12
        heights = Array(repeating: 0, count: Self.columnCount(width))
        canvas = PileCanvas(width: width)
        picture.contentsScale = PileCanvas.pixelsPerPoint
        layer.addSublayer(picture)
        redraw()
    }

    func snapshot() -> (image: CGImage, frame: CGRect)? {
        guard let contents = picture.contents else { return nil }
        return (contents as! CGImage, picture.frame)
    }

    // MARK: Changing the pile

    /// Lets snow fall along the whole surface, `depth` points of it on average.
    func grow(by depth: CGFloat, wind: Wind) {
        let averageFlakeArea: CGFloat = 1.2
        let isFirstDusting = surface == .window && averageDepth < 1.5
        flakesDue += depth * (isFirstDusting ? 4 : 1) * width / averageFlakeArea
        let count = Int(flakesDue)
        flakesDue -= CGFloat(count)

        var hasLanded = false
        for _ in 0 ..< count where dropFlake(wind: wind) { hasLanded = true }
        if hasLanded || needsRedraw { redraw() }
    }

    /// Clears a stretch of the surface and returns how much snow was there.
    func sweep(_ span: ClosedRange<CGFloat>) -> CGFloat {
        let first = max(0, Int(span.lowerBound))
        let last = min(heights.count - 1, Int(span.upperBound))
        guard first <= last else { return 0 }
        let sweptSnow = heights[first ... last].reduce(0, +)
        guard sweptSnow > 0 else { return 0 }

        for column in first ... last { heights[column] = 0 }
        canvas.erase(columns: first ... last)
        hideUntilRedraw(columns: first ... last)
        return sweptSnow
    }

    func resize(to newWidth: CGFloat) {
        guard newWidth != width else { return }
        canvas = canvas.resized(to: newWidth)
        let kept = heights.prefix(Self.columnCount(newWidth))
        heights = kept + Array(repeating: 0, count: Self.columnCount(newWidth) - kept.count)
        trimToLimit()
        redraw()
    }

    func clear() {
        heights = Array(repeating: 0, count: heights.count)
        canvas = PileCanvas(width: width)
        redraw()
    }

    // MARK: Landing flakes

    private static func columnCount(_ width: CGFloat) -> Int { max(1, Int(width)) }

    /// Varies along the surface, so a full pile is uneven.
    private func depthLimit(at column: Int) -> CGFloat {
        let x = CGFloat(column)
        let waves = 0.17 * sin(x / 131 + wavePhases[0])
            + 0.10 * sin(x / 43 + wavePhases[1])
            + 0.06 * sin(x / 17 + wavePhases[2])
            + 0.03 * sin(x / 7 + wavePhases[3])
        switch surface {
        case .ground:
            return maxDepth * (1 + waves)
        case .window:
            let slopeAtEnds = min(1, max(0, min(x, width - x) / 34))
            return maxDepth * (0.72 + 0.75 * waves) * sin(slopeAtEnds * .pi / 2)
        }
    }

    private func dropFlake(wind: Wind) -> Bool {
        let landing = landingColumn(wind: wind)
        guard .random(in: 0 ..< 1.35) < depthLimit(at: landing) / maxDepth else { return false }
        let column = rollDownhill(from: landing)
        guard heights[column] < depthLimit(at: column) else { return false }

        let singleFlakeRadius = CGFloat.random(in: 0.5 ... 0.95)
        let isClump = Int.random(in: 0 ..< 14) == 0
        let radius = isClump ? singleFlakeRadius + 0.5 : singleFlakeRadius
        let halfWidth = radius * .random(in: 1.0 ... 1.35)
        let center = CGPoint(x: CGFloat(column) + .random(in: 0 ..< 1), y: heights[column] + radius * 0.3)
        canvas.paintFlake(at: center, halfWidth: halfWidth, halfHeight: radius)
        raiseSurface(around: column, halfWidth: halfWidth, height: radius * 0.95)
        return true
    }

    private func landingColumn(wind: Wind) -> Int {
        let position = CGFloat.random(in: 0 ..< 1)
        let crowdedRight = pow(position, 0.75)
        let blown = switch wind {
        case .left: 1 - crowdedRight
        case .calm: position
        case .right: crowdedRight
        }
        return min(heights.count - 1, Int(blown * CGFloat(heights.count)))
    }

    private func rollDownhill(from start: Int) -> Int {
        let stride = 2
        let steepestStableStep: CGFloat = 1.3
        var column = start
        for _ in 0 ..< 6 {
            let left = column >= stride ? heights[column - stride] : .infinity
            let right = column + stride < heights.count ? heights[column + stride] : .infinity
            guard heights[column] - min(left, right) > steepestStableStep else { break }
            column += left < right ? -stride : stride
        }
        return column
    }

    private func raiseSurface(around column: Int, halfWidth: CGFloat, height: CGFloat) {
        let reach = Int(halfWidth.rounded(.up))
        for neighbour in max(0, column - reach) ... min(heights.count - 1, column + reach) {
            let offset = CGFloat(neighbour - column) / halfWidth
            if abs(offset) < 1 { heights[neighbour] += height * (1 - offset * offset).squareRoot() }
        }
    }

    private func trimToLimit() {
        for column in heights.indices where heights[column] > depthLimit(at: column) + 1 {
            heights[column] = depthLimit(at: column)
            canvas.erase(columns: column ... column, above: heights[column])
        }
    }

    // MARK: Showing the pile

    /// Redrawing a wide pile is too slow for every step of the broom, so the swept part is
    /// masked until the next snowfall redraws it.
    private func hideUntilRedraw(columns: ClosedRange<Int>) {
        let swept = sweptSinceRedraw.map {
            min($0.lowerBound, columns.lowerBound) ... max($0.upperBound, columns.upperBound)
        } ?? columns
        sweptSinceRedraw = swept
        needsRedraw = true
        sweptMask.path = canvas.maskHiding(columns: swept)
        picture.mask = sweptMask
    }

    private func redraw() {
        guard isShown else {
            needsRedraw = true
            return
        }
        needsRedraw = false
        sweptSinceRedraw = nil
        picture.mask = nil
        picture.frame = canvas.frame
        picture.contents = canvas.render(heights: heights, maxDepth: maxDepth)
    }
}
