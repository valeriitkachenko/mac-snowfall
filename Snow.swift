import AppKit

enum Amount: Int, CaseIterable {
    case light, medium, blizzard

    var title: String { ["Light", "Medium", "Blizzard"][rawValue] }
    var factor: Float { [0.4, 1.0, 3.0][rawValue] }
}

enum Wind: Int, CaseIterable {
    case left, calm, right

    var title: String { ["Blowing Left", "Calm", "Blowing Right"][rawValue] }
    /// Slant of the falling snow, in radians away from straight down.
    var tilt: CGFloat { [-0.35, 0, 0.35][rawValue] }
}

enum FlakeSize: Int, CaseIterable {
    case tiny, small, medium, large, huge

    var title: String { ["Tiny", "Small", "Medium", "Large", "Huge"][rawValue] }
    var factor: CGFloat { [0.45, 0.7, 1.0, 1.5, 2.2][rawValue] }
}

enum FlakeStyle: Int, CaseIterable {
    case soft, crystals, fluffy, pixel

    var title: String { ["Soft", "Crystals", "Fluffy", "Pixel"][rawValue] }
    /// Detailed shapes need more room than a plain dot to be recognisable.
    var factor: CGFloat { [1.1, 1.9, 1.5, 1.1][rawValue] }
    var spin: CGFloat { [0, 0.9, 0.5, 0][rawValue] }
    var images: [CGImage] {
        switch self {
        case .soft: return FlakeArt.soft
        case .crystals: return FlakeArt.crystals
        case .fluffy: return FlakeArt.fluffy
        case .pixel: return FlakeArt.pixel
        }
    }
}

/// The flake pictures, each drawn once. They are 32 points across at 4 pixels a point,
/// which keeps large flakes sharp.
enum FlakeArt {
    static let pixelsPerPoint: CGFloat = 4

    /// Draws in a square running from -1 to 1 in both directions.
    private static func image(_ draw: (CGContext) -> Void) -> CGImage {
        let size = 128
        let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        // A faint blue-grey rim keeps flakes visible on white windows.
        ctx.setShadow(offset: .zero, blur: 9, color: CGColor(red: 0.2, green: 0.34, blue: 0.56, alpha: 0.6))
        ctx.translateBy(x: 64, y: 64)
        ctx.scaleBy(x: 56, y: 56)
        ctx.beginTransparencyLayer(auxiliaryInfo: nil)
        draw(ctx)
        ctx.endTransparencyLayer()
        return ctx.makeImage()!
    }

    private static func puff(_ ctx: CGContext, _ center: CGPoint, _ radius: CGFloat, _ strength: CGFloat) {
        let colors = [CGColor(red: 1, green: 1, blue: 1, alpha: strength),
                      CGColor(red: 0.93, green: 0.96, blue: 1, alpha: 0.9 * strength),
                      CGColor(red: 0.85, green: 0.91, blue: 1, alpha: 0)] as CFArray
        let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  colors: colors, locations: [0, 0.5, 1])!
        ctx.drawRadialGradient(gradient, startCenter: center, startRadius: 0,
                               endCenter: center, endRadius: radius, options: [])
    }

    static let soft = [image { puff($0, .zero, 1, 1) }]

    /// Uneven clumps, like big wet flakes stuck together.
    static let fluffy: [CGImage] = (0 ..< 5).map { shape in
        image { ctx in
            // Small tufts wound outwards from the middle, lopsided in a different way each time.
            for k in 0 ..< 13 {
                let a = CGFloat(k) * 2.4 + CGFloat(shape) * 1.3
                let wobble = 0.5 + 0.5 * sin(CGFloat(k * (shape + 3)) * 1.7)
                let out = 0.62 * (CGFloat(k) / 12).squareRoot() * (0.6 + 0.4 * wobble)
                puff(ctx, CGPoint(x: cos(a) * out * 1.1, y: sin(a) * out * 0.85), 0.22 + 0.16 * wobble, 0.95)
            }
        }
    }

    /// Six-armed crystals. Each arm has side branches: (distance out, length).
    static let crystals: [CGImage] = [
        crystal(branches: [(0.45, 0.26), (0.68, 0.18)], plate: 0),
        crystal(branches: [(0.35, 0.18), (0.55, 0.3), (0.76, 0.14)], plate: 0.2),
        crystal(branches: [(0.6, 0.28)], plate: 0.3),
    ]

    private static func crystal(branches: [(CGFloat, CGFloat)], plate: CGFloat) -> CGImage {
        image { ctx in
            let lines = CGMutablePath()
            for arm in 0 ..< 6 {
                let a = CGFloat(arm) * .pi / 3
                func at(_ out: CGFloat, _ side: CGFloat) -> CGPoint {
                    CGPoint(x: cos(a) * out - sin(a) * side, y: sin(a) * out + cos(a) * side)
                }
                lines.move(to: .zero)
                lines.addLine(to: at(0.88, 0))
                for (out, length) in branches {
                    for side in [-1, 1] as [CGFloat] {
                        lines.move(to: at(out, 0))
                        lines.addLine(to: at(out + length * 0.5, side * length * 0.866))
                    }
                }
            }
            if plate > 0 {
                for k in 0 ... 6 {
                    let a = CGFloat(k) * .pi / 3
                    let p = CGPoint(x: cos(a) * plate, y: sin(a) * plate)
                    if k == 0 { lines.move(to: p) } else { lines.addLine(to: p) }
                }
            }
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)
            // A pale blue edge first, so crystals show up on light windows too.
            for (width, color) in [(0.2, CGColor(red: 0.62, green: 0.76, blue: 0.95, alpha: 0.55)),
                                   (0.115, CGColor(gray: 1, alpha: 1))] as [(CGFloat, CGColor)] {
                ctx.setLineWidth(width)
                ctx.setStrokeColor(color)
                ctx.addPath(lines)
                ctx.strokePath()
            }
        }
    }

    /// Blocky flakes for a retro game look.
    static let pixel: [CGImage] = [
        ["..#..", ".###.", "#####", ".###.", "..#.."],
        ["#.#.#", ".###.", "#####", ".###.", "#.#.#"],
        [".....", ".###.", ".###.", ".###.", "....."],
    ].map { rows in
        image { ctx in
            ctx.setShouldAntialias(false)
            let step: CGFloat = 0.375
            for (r, row) in rows.enumerated() {
                for (c, mark) in row.enumerated() where mark == "#" {
                    let shade = r >= 3 ? CGColor(red: 0.8, green: 0.89, blue: 1, alpha: 1) : CGColor(gray: 1, alpha: 1)
                    ctx.setFillColor(shade)
                    ctx.fill(CGRect(x: (CGFloat(c) - 2.5) * step, y: (1.5 - CGFloat(r)) * step,
                                    width: step, height: step))
                }
            }
        }
    }
}

func makeSnow(size: CGSize, amount: Amount, wind: Wind,
              flakeSize: FlakeSize, style: FlakeStyle) -> CAEmitterLayer {
    let emitter = CAEmitterLayer()
    emitter.frame = CGRect(origin: .zero, size: size)
    emitter.emitterShape = .line
    // Start above the screen, only as far to the side as the wind can carry flakes in.
    let drift = tan(wind.tilt) * size.height
    let line = size.width * 1.12 + abs(drift)
    emitter.emitterPosition = CGPoint(x: (size.width - drift) / 2, y: size.height + 40)
    emitter.emitterSize = CGSize(width: line, height: 1)
    emitter.seed = UInt32.random(in: .min ... .max)

    let widthScale = Float(line / (1440 * 1.8))
    let images = style.images
    // (scale, fall speed, flakes per second, opacity): far, middle, near
    let depths: [(CGFloat, CGFloat, Float, Float)] = [
        (0.16, 35, 14, 0.55),
        (0.28, 60, 8, 0.8),
        (0.48, 95, 3, 0.95),
    ]
    emitter.emitterCells = depths.flatMap { scale, speed, rate, opacity in
        images.map { image in
            let cell = CAEmitterCell()
            cell.contents = image
            cell.contentsScale = FlakeArt.pixelsPerPoint
            cell.birthRate = rate * amount.factor * widthScale / Float(images.count)
            cell.lifetime = Float((size.height + 80) / (speed * 0.75 * cos(abs(wind.tilt) + 0.16)))
            cell.velocity = speed
            cell.velocityRange = speed * 0.25
            // For a line emitter this angle starts from straight down, not from the x axis.
            cell.emissionLongitude = wind.tilt
            cell.emissionRange = .pi / 10
            cell.scale = scale * flakeSize.factor * style.factor
            cell.scaleRange = cell.scale * 0.35
            cell.color = CGColor(red: 1, green: 1, blue: 1, alpha: CGFloat(opacity))
            cell.spinRange = style.spin
            return cell
        }
    }
    // Start with the sky already full instead of waiting for flakes to arrive.
    emitter.beginTime = CACurrentMediaTime() - 40
    return emitter
}
