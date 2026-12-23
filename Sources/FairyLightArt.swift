import CoreGraphics

/// Pictures of single lights, pointing up from the wire.
struct FairyLightArt {
    struct Light {
        let bulb: CGImage
        let glow: CGImage
    }

    static let pixelsPerPoint: CGFloat = 4
    static let glowDiameter: CGFloat = 26
    static let glowSize = CGSize(width: glowDiameter, height: glowDiameter)
    /// How many kinds of light take turns along a wire.
    static let kindCount = 4

    let wireColor: CGColor
    let bulbSize: CGSize
    /// From the wire to the middle of the glow.
    let glowDistance: CGFloat
    let lights: [Light]

    static func of(_ style: LightStyle) -> FairyLightArt {
        switch style {
        case .classic: classic
        case .warm: warm
        case .icy: icy
        case .stars: stars
        }
    }

    private static let classic = FairyLightArt(
        wireColor: .hex(0x2F4A3A), bulbSize: CGSize(width: 6, height: 9), glowDistance: 5.4,
        colors: [0xE8604F, 0xF5BE4B, 0x67B57A, 0x6FA5DC], drawBulb: drawTeardrop)

    private static let warm = FairyLightArt(
        wireColor: .hex(0x5A4632), bulbSize: CGSize(width: 7, height: 8.5), glowDistance: 5.2,
        colors: [0xFFCB73, 0xFFD98F, 0xFFC466, 0xFFE0A3], drawBulb: drawGlobe)

    private static let icy = FairyLightArt(
        wireColor: .hex(0x7F95AD), bulbSize: CGSize(width: 6, height: 11), glowDistance: 5.8,
        colors: [0x9CCBF2, 0xC9E4FA, 0x86B8EA, 0xDDEBFA], drawBulb: drawCrystal)

    private static let stars = FairyLightArt(
        wireColor: .hex(0x6B5836), bulbSize: CGSize(width: 11, height: 12), glowDistance: 6.3,
        colors: [0xF7C64F, 0xFFE9B0, 0xF2B23E, 0xFFDF94], drawBulb: drawStar)

    private init(wireColor: CGColor, bulbSize: CGSize, glowDistance: CGFloat, colors: [Int],
                 drawBulb: (CGContext, _ color: CGColor, _ socket: CGColor) -> Void) {
        self.wireColor = wireColor
        self.bulbSize = bulbSize
        self.glowDistance = glowDistance
        lights = colors.map { color in
            Light(bulb: Self.draw(size: bulbSize) { drawBulb($0, .hex(color), wireColor) },
                  glow: Self.glow(.hex(color)))
        }
    }

    // MARK: Bulbs

    private static func drawTeardrop(in context: CGContext, color: CGColor, socket: CGColor) {
        let glass = CGMutablePath()
        glass.move(to: CGPoint(x: 1.7, y: 2.4))
        glass.addCurve(to: CGPoint(x: 3, y: 8.7),
                       control1: CGPoint(x: -0.4, y: 5.2), control2: CGPoint(x: 1, y: 8))
        glass.addCurve(to: CGPoint(x: 4.3, y: 2.4),
                       control1: CGPoint(x: 5, y: 8), control2: CGPoint(x: 6.4, y: 5.2))
        glass.closeSubpath()
        context.fill(glass, with: color)
        context.fill(CGRect(x: 1.7, y: 0, width: 2.6, height: 2.7), with: socket)
        context.fillEllipse(CGRect(x: 1.7, y: 5, width: 1, height: 2), with: .hex(0xFFFFFF, alpha: 0.6))
    }

    private static func drawGlobe(in context: CGContext, color: CGColor, socket: CGColor) {
        context.fillEllipse(CGRect(x: 0.5, y: 2.2, width: 6, height: 6), with: color)
        context.fill(CGRect(x: 2.3, y: 0, width: 2.4, height: 2.7), with: socket)
        context.fillEllipse(CGRect(x: 1.7, y: 5.2, width: 1.3, height: 1.6), with: .hex(0xFFFFFF, alpha: 0.7))
    }

    private static func drawCrystal(in context: CGContext, color: CGColor, socket: CGColor) {
        let tip = CGPoint(x: 3, y: 10.8), base = CGPoint(x: 3, y: 1.6)
        let left = CGPoint(x: 0.4, y: 5), right = CGPoint(x: 5.6, y: 5)
        context.fill(polygon([base, right, tip, left]), with: color)
        context.fill(polygon([base, left, tip]), with: .hex(0xFFFFFF, alpha: 0.45))
        context.fill(CGRect(x: 2, y: 0, width: 2, height: 2.3), with: socket)
    }

    private static func drawStar(in context: CGContext, color: CGColor, socket: CGColor) {
        let center = CGPoint(x: 5.5, y: 6.3)
        let corners = (0 ..< 10).map { corner in
            let radius: CGFloat = corner.isMultiple(of: 2) ? 5.1 : 2.5
            let angle = .pi / 2 + CGFloat(corner) * .pi / 5
            return CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
        }
        context.fill(CGRect(x: 4.9, y: 0, width: 1.2, height: 4), with: socket)
        context.setLineJoin(.round)
        context.setLineWidth(0.8)
        context.setStrokeColor(color)
        context.addPath(polygon(corners))
        context.strokePath()
        context.fill(polygon(corners), with: color)
    }

    private static func polygon(_ corners: [CGPoint]) -> CGPath {
        let path = CGMutablePath()
        path.addLines(between: corners)
        path.closeSubpath()
        return path
    }

    // MARK: Glow

    private static func glow(_ color: CGColor) -> CGImage {
        draw(size: glowSize) { context in
            let center = CGPoint(x: glowDiameter / 2, y: glowDiameter / 2)
            let halo = [color.copy(alpha: 0.6)!, color.copy(alpha: 0.22)!, color.transparent]
            context.fillCircle(center: center, radius: glowDiameter / 2, with: .through(halo, at: [0, 0.4, 1]))
            let warmCore = CGColor.hex(0xFFF6DC, alpha: 0.75)
            context.fillCircle(center: center, radius: 2.2,
                               with: .through([warmCore, warmCore.transparent], at: [0, 1]))
        }
    }

    // MARK: Pictures for the panel

    private static let sampleSize = CGSize(width: 18, height: 18)

    static func sample(of style: LightStyle) -> CGImage { samples[style]! }

    private static let samples = Dictionary(uniqueKeysWithValues: LightStyle.allCases.map { ($0, drawSample(of($0))) })

    private static func drawSample(_ art: FairyLightArt) -> CGImage {
        draw(size: sampleSize) { context in
            let whole = CGRect(origin: .zero, size: sampleSize)
            context.draw(art.lights[0].bulb, in: whole.insetBy(dx: (sampleSize.width - art.bulbSize.width) / 2,
                                                               dy: (sampleSize.height - art.bulbSize.height) / 2))
            context.draw(art.lights[0].glow, in: whole)
        }
    }

    static func windowPicture(lit side: WindowSides) -> CGImage {
        draw(size: CGSize(width: 28, height: 28)) { context in
            let window = CGRect(x: 3, y: 6, width: 22, height: 16)
            context.addPath(CGPath(roundedRect: window, cornerWidth: 3, cornerHeight: 3, transform: nil))
            context.setFillColor(.hex(0xFFFFFF, alpha: 0.35))
            context.fillPath()

            let isUpright = side == .left || side == .right
            let edge = switch side {
            case .left: CGPoint(x: window.minX, y: window.midY)
            case .right: CGPoint(x: window.maxX, y: window.midY)
            case .bottom: CGPoint(x: window.midX, y: window.minY)
            default: CGPoint(x: window.midX, y: window.maxY)
            }
            for offset in isUpright ? [-5, 0, 5] : [-9, -4.5, 0, 4.5, 9] as [CGFloat] {
                let center = CGPoint(x: edge.x + (isUpright ? 0 : offset), y: edge.y + (isUpright ? offset : 0))
                context.fillEllipse(CGRect(x: center.x - 1.4, y: center.y - 1.4, width: 2.8, height: 2.8),
                                    with: .hex(0xFFD27A))
            }
        }
    }

    private static func draw(size: CGSize, _ drawing: (CGContext) -> Void) -> CGImage {
        let context = CGContext.bitmap(width: Int(size.width * pixelsPerPoint),
                                       height: Int(size.height * pixelsPerPoint))
        context.scaleBy(x: pixelsPerPoint, y: pixelsPerPoint)
        drawing(context)
        return context.makeImage()!
    }
}

private extension CGContext {
    func fill(_ path: CGPath, with color: CGColor) {
        addPath(path)
        setFillColor(color)
        fillPath()
    }

    func fill(_ rect: CGRect, with color: CGColor) {
        setFillColor(color)
        fill(rect)
    }

    func fillEllipse(_ rect: CGRect, with color: CGColor) {
        setFillColor(color)
        fillEllipse(in: rect)
    }
}
