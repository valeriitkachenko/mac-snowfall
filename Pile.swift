import AppKit

/// Snow lying along the bottom of a screen or the top of a window. It is built up
/// flake by flake: each one lands, rolls to a low spot and is painted where it stops.
final class Pile {
    private static let scale: CGFloat = 2      // pixels per point
    private static let pad: CGFloat = 4        // room around the snow for its shadow
    private static let tallest: CGFloat = 26

    /// Add this to a layer tree; its origin is the left end of the surface.
    let layer = CALayer()
    private let picture = CALayer()

    private(set) var width: CGFloat
    /// Snow depth at every point along the surface.
    private(set) var heights: [CGFloat]
    /// Typical depth of a full pile on the ground, greatest depth on a window.
    var maxDepth: CGFloat { didSet { if maxDepth < oldValue { trim(); redraw() } } }

    private let onWindow: Bool
    private var canvas: CGContext
    private var swept: ClosedRange<Int>?       // hidden by the mask until redrawn
    private let broomMask = CAShapeLayer()
    /// Snow behind other windows still gathers, but is not drawn until it shows.
    var isShown = true { didSet { if isShown && stale { redraw() } } }
    private var stale = false                  // swept since it was last drawn
    private var owed: CGFloat = 0              // part of a flake carried to the next call
    private let phase = (0 ..< 4).map { _ in CGFloat.random(in: 0 ..< 2 * .pi) }

    init(width: CGFloat, onWindow: Bool = false) {
        self.width = width
        self.onWindow = onWindow
        maxDepth = onWindow ? 8 : 12
        heights = Array(repeating: 0, count: Pile.columns(width))
        canvas = Pile.makeCanvas(width: width)
        picture.contentsScale = Pile.scale
        layer.addSublayer(picture)
        redraw()
    }

    private static func columns(_ width: CGFloat) -> Int { max(1, Int(width)) }

    private static func makeCanvas(width: CGFloat) -> CGContext {
        let ctx = CGContext(data: nil, width: Int((width + 2 * pad) * scale),
                            height: Int((tallest + 2 * pad) * scale), bitsPerComponent: 8,
                            bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            // The layout the graphics chip wants, so nothing is converted later
                            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
        ctx.scaleBy(x: scale, y: scale)
        ctx.translateBy(x: pad, y: pad)
        return ctx
    }

    /// Flakes lit from above: white on top, a cool shade underneath.
    private static let flakes: [CGImage] = [0.0, 0.35, 0.7, 1.0].map { shade in
        let size = 24
        let space = CGColorSpace(name: CGColorSpace.sRGB)!
        let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8,
                            bytesPerRow: 0, space: space,
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        let low = CGColor(red: 0.945 - 0.05 * shade, green: 0.965 - 0.03 * shade, blue: 0.99, alpha: 1)
        let clear = low.copy(alpha: 0)!
        let c = CGPoint(x: 12, y: 12)
        let body = CGGradient(colorsSpace: space, colors: [low, low, clear] as CFArray,
                              locations: [0, 0.45, 1])!
        ctx.drawRadialGradient(body, startCenter: c, startRadius: 0, endCenter: c, endRadius: 12, options: [])
        let white = CGColor(red: 1, green: 1, blue: 1, alpha: 1)
        let light = CGGradient(colorsSpace: space, colors: [white, white.copy(alpha: 0)!] as CFArray,
                               locations: [0.15, 1])!
        ctx.setBlendMode(.sourceAtop)
        let top = CGPoint(x: 11, y: 15)
        ctx.drawRadialGradient(light, startCenter: top, startRadius: 0, endCenter: top, endRadius: 10, options: [])
        return ctx.makeImage()!
    }

    /// The deepest the snow can get at a point. It varies, so a full pile is uneven.
    private func limit(_ i: Int) -> CGFloat {
        let x = CGFloat(i)
        let waves = 0.17 * sin(x / 131 + phase[0]) + 0.10 * sin(x / 43 + phase[1])
            + 0.06 * sin(x / 17 + phase[2]) + 0.03 * sin(x / 7 + phase[3])
        guard onWindow else { return maxDepth * (1 + waves) }
        // Slope down to nothing at both ends, like snow on a ledge.
        let edge = min(1, max(0, min(x, width - x) / 34))
        return maxDepth * (0.72 + 0.75 * waves) * sin(edge * .pi / 2)
    }

    /// Lets `depth` points of snow fall, on average, along the whole surface.
    /// `wind` runs from -1 (drifts to the left) to 1 (drifts to the right).
    func grow(by depth: CGFloat, wind: CGFloat) {
        // A window's first dusting comes quicker, so it is soon visible.
        let boost: CGFloat = onWindow && averageDepth < 1.5 ? 4 : 1
        owed += depth * boost * width / 1.2    // an average flake adds about 1.2 square points
        let count = Int(owed)
        owed -= CGFloat(count)

        var landed = false
        for _ in 0 ..< count where dropFlake(wind: wind) { landed = true }
        if landed || stale { redraw() }
    }

    private func dropFlake(wind: CGFloat) -> Bool {
        let n = heights.count
        var spot = CGFloat.random(in: 0 ..< 1)
        if wind != 0 {
            spot = pow(spot, 0.75)             // crowd towards 1
            if wind < 0 { spot = 1 - spot }
        }
        var i = min(n - 1, Int(spot * CGFloat(n)))
        // More snow gathers where the pile will be deepest.
        guard CGFloat.random(in: 0 ..< 1.35) < limit(i) / maxDepth else { return false }

        // Roll downhill off steep spots.
        for _ in 0 ..< 6 {
            let left = i >= 2 ? heights[i - 2] : .infinity
            let right = i + 2 < n ? heights[i + 2] : .infinity
            let lower = min(left, right)
            guard heights[i] - lower > 1.3 else { break }
            i += left < right ? -2 : 2
        }
        guard heights[i] < limit(i) else { return false }

        // Mostly small flakes, now and then a clump.
        let r = CGFloat.random(in: 0.5 ... 0.95) + (Int.random(in: 0 ..< 14) == 0 ? 0.5 : 0)
        let wide = r * CGFloat.random(in: 1.0 ... 1.35)
        let x = CGFloat(i) + CGFloat.random(in: 0 ..< 1)
        let y = heights[i] + r * 0.3
        canvas.saveGState()
        canvas.translateBy(x: x, y: y)
        canvas.rotate(by: CGFloat.random(in: -0.4 ... 0.4))
        // The soft rim of the image is faint, so paint it a little larger.
        canvas.draw(Pile.flakes.randomElement()!,
                    in: CGRect(x: -wide * 1.5, y: -r * 1.5, width: wide * 3, height: r * 3))
        canvas.restoreGState()

        let reach = Int(wide.rounded(.up))
        for j in max(0, i - reach) ... min(n - 1, i + reach) {
            let d = CGFloat(j - i) / wide
            if abs(d) < 1 { heights[j] += r * 0.95 * (1 - d * d).squareRoot() }
        }
        return true
    }

    /// The drawn snow and where it lies, measured from the pile's origin.
    func snapshot() -> (CGImage, CGRect)? {
        guard let contents = picture.contents else { return nil }
        return (contents as! CGImage, picture.frame)
    }

    var averageDepth: CGFloat { heights.reduce(0, +) / CGFloat(heights.count) }

    /// Clears the snow over a stretch and returns how much was there.
    func sweep(_ span: ClosedRange<CGFloat>) -> CGFloat {
        let first = max(0, Int(span.lowerBound)), last = min(heights.count - 1, Int(span.upperBound))
        guard first <= last else { return 0 }
        let snow = heights[first ... last].reduce(0, +)
        guard snow > 0 else { return 0 }
        for i in first ... last { heights[i] = 0 }
        canvas.clear(CGRect(x: CGFloat(first), y: -Pile.pad, width: CGFloat(last - first + 1),
                            height: Pile.tallest + 2 * Pile.pad))
        // Redrawing a wide pile is slow. Hide the swept part for now; the next
        // snowfall, at most a second away, draws it properly.
        stale = true
        let from = min(swept?.lowerBound ?? first, first), to = max(swept?.upperBound ?? last, last)
        swept = from ... to
        let left = CGMutablePath()
        let tall = Pile.tallest + 2 * Pile.pad
        left.addRect(CGRect(x: 0, y: 0, width: CGFloat(from) + Pile.pad, height: tall))
        left.addRect(CGRect(x: CGFloat(to + 1) + Pile.pad, y: 0, width: max(0, width - CGFloat(to)), height: tall))
        broomMask.path = left
        picture.mask = broomMask
        return snow
    }

    func resize(to newWidth: CGFloat) {
        guard newWidth != width else { return }
        let old = canvas.makeImage()
        width = newWidth
        canvas = Pile.makeCanvas(width: newWidth)
        if let old {
            canvas.draw(old, in: CGRect(x: -Pile.pad, y: -Pile.pad,
                                        width: CGFloat(old.width) / Pile.scale,
                                        height: CGFloat(old.height) / Pile.scale))
        }
        let count = Pile.columns(newWidth)
        if count < heights.count {
            heights.removeLast(heights.count - count)
        } else {
            heights += Array(repeating: 0, count: count - heights.count)
        }
        trim()
        redraw()
    }

    /// Knocks off snow that is deeper than allowed, such as at a new window corner.
    private func trim() {
        for i in heights.indices where heights[i] > limit(i) + 1 {
            heights[i] = limit(i)
            canvas.clear(CGRect(x: CGFloat(i), y: heights[i], width: 1, height: Pile.tallest))
        }
    }

    func clear() {
        heights = Array(repeating: 0, count: heights.count)
        canvas = Pile.makeCanvas(width: width)
        redraw()
    }

    /// Packs the snow under the surface, so nothing shows through between flakes.
    private func fillGaps(in out: CGContext) {
        let n = heights.count
        let path = CGMutablePath()
        path.move(to: .zero)
        for i in 0 ..< n {
            // Follow the lowest nearby spot, which leaves the fluffy edge alone.
            let near = heights[max(0, i - 2) ... min(n - 1, i + 2)].min()!
            path.addLine(to: CGPoint(x: CGFloat(i) + 0.5, y: max(0, near - 0.3)))
        }
        path.addLine(to: CGPoint(x: width, y: 0))
        path.closeSubpath()
        out.setBlendMode(.destinationOver)
        out.setFillColor(CGColor(red: 0.94, green: 0.96, blue: 0.99, alpha: 1))
        out.addPath(path)
        out.fillPath()
    }

    /// Adds shading and a faint shadow to the flakes and shows the result.
    private func redraw() {
        guard isShown else { stale = true; return }
        stale = false
        swept = nil
        picture.mask = nil
        guard let snow = canvas.makeImage() else { return }
        let out = Pile.makeCanvas(width: width)
        let full = CGRect(x: -Pile.pad, y: -Pile.pad, width: CGFloat(snow.width) / Pile.scale,
                          height: CGFloat(snow.height) / Pile.scale)
        out.draw(snow, in: full)
        fillGaps(in: out)
        // Deeper snow is a little bluer.
        out.setBlendMode(.sourceAtop)
        let blue = CGColor(red: 0.62, green: 0.74, blue: 0.92, alpha: 0.38)
        let fade = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
                              colors: [blue, blue.copy(alpha: 0)!] as CFArray, locations: [0, 1])!
        out.drawLinearGradient(fade, start: .zero, end: CGPoint(x: 0, y: maxDepth * 0.7),
                               options: .drawsBeforeStartLocation)
        // The shadow keeps snow visible against white windows.
        out.setBlendMode(.destinationOver)
        out.setShadow(offset: .zero, blur: 2.5 * Pile.scale,
                      color: CGColor(red: 0.18, green: 0.28, blue: 0.45, alpha: 0.5))
        out.draw(snow, in: full)
        out.setShadow(offset: .zero, blur: 0, color: nil)
        picture.frame = full
        picture.contents = out.makeImage()
    }
}
