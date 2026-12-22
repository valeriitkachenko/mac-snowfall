import AppKit

/// Draws the sweeping animals. Each has one short loop of pictures, drawn the first
/// time it is needed and then replayed.
/// They face right, with their feet around (0, 0).
enum AnimalArt {
    static let art = CGRect(x: -34, y: -4, width: 72, height: 72)
    static let pixels: CGFloat = 3
    static let broomReach: CGFloat = 27
    private static let count = 34              // pictures in a loop
    private static let period = 1.13            // seconds in a loop
    private static var loops: [Int: CGImage] = [:]

    static func frame(_ animal: Animal, at time: Double) -> CGImage {
        let step = Int(time / period * Double(count)) % count
        let blinking = time.truncatingRemainder(dividingBy: 3.1) < 0.13
        let key = (animal.rawValue * 2 + (blinking ? 1 : 0)) * 100 + step
        if let done = loops[key] { return done }
        let ctx = CGContext(data: nil, width: Int(art.width * pixels), height: Int(art.height * pixels),
                            bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
        ctx.scaleBy(x: pixels, y: pixels)
        ctx.translateBy(x: -art.minX, y: -art.minY)
        Painter(ctx: ctx, animal: animal, phase: CGFloat(step) / CGFloat(count) * 2 * .pi, blinking: blinking).paint()
        let image = ctx.makeImage()!
        loops[key] = image
        return image
    }
}

private func rgb(_ hex: Int, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255,
            blue: CGFloat(hex & 255) / 255, alpha: alpha)
}
private func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

private struct Look {
    /// Light and shaded fur, soft outline, pale parts, markings, scarf and its stripes, sweater and its pattern.
    let light, fur, ink, pale, mark, scarf, stripe, sweater, knit: CGColor

    static let all: [Animal: Look] = [
        .raccoon: Look(light: rgb(0xB9B2AC), fur: rgb(0x9C948F), ink: rgb(0x5E5652), pale: rgb(0xF5EDE2),
                       mark: rgb(0x6F6764), scarf: rgb(0xC4574A), stripe: rgb(0xF0D9C4),
                       sweater: rgb(0xE0AE55), knit: rgb(0xF6E3BC)),
        .cat: Look(light: rgb(0xF0B982), fur: rgb(0xE09F63), ink: rgb(0x8E5B34), pale: rgb(0xFBEFDD),
                   mark: rgb(0xC67F45), scarf: rgb(0x4F8F8B), stripe: rgb(0xD9E8DD),
                   sweater: rgb(0xF3E6D0), knit: rgb(0x7FB0A8)),
        .bear: Look(light: rgb(0xB08764), fur: rgb(0x96704F), ink: rgb(0x5C4230), pale: rgb(0xE6CDAA),
                    mark: rgb(0x7D5B3F), scarf: rgb(0x5B7FA8), stripe: rgb(0xEAE6DA),
                    sweater: rgb(0x6F9166), knit: rgb(0xE9E8CF)),
        .deer: Look(light: rgb(0xCFA57C), fur: rgb(0xB58A60), ink: rgb(0x71523A), pale: rgb(0xF8EBD8),
                    mark: rgb(0x7C5A3E), scarf: rgb(0x54855F), stripe: rgb(0xEFE3C2),
                    sweater: rgb(0xBF4F47), knit: rgb(0xF8E9D6)),
    ]
}

private struct Painter {
    let ctx: CGContext
    let animal: Animal
    let phase: CGFloat
    let blinking: Bool

    private var look: Look { Look.all[animal]! }
    private let weight: CGFloat = 0.9

    // MARK: Tools

    private func path(_ build: (CGMutablePath) -> Void) -> CGPath {
        let path = CGMutablePath()
        build(path)
        return path
    }

    private func oval(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, turn: CGFloat = 0) -> CGPath {
        var t = CGAffineTransform(translationX: x, y: y).rotated(by: turn)
        return CGPath(ellipseIn: CGRect(x: -rx, y: -ry, width: rx * 2, height: ry * 2), transform: &t)
    }

    private func fill(_ shape: CGPath, _ color: CGColor) {
        ctx.addPath(shape)
        ctx.setFillColor(color)
        ctx.fillPath()
    }

    /// Fills with light from the top left and draws an outline.
    private func solid(_ shape: CGPath, _ light: CGColor, _ shade: CGColor, ink: CGColor? = nil) {
        let box = shape.boundingBoxOfPath
        ctx.saveGState()
        ctx.addPath(shape)
        ctx.clip()
        let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
                           colors: [light, shade] as CFArray, locations: [0.15, 1])!
        ctx.drawRadialGradient(g, startCenter: p(box.midX - box.width * 0.12, box.maxY - box.height * 0.2), startRadius: 0,
                               endCenter: p(box.midX, box.midY), endRadius: max(box.width, box.height) * 0.68,
                               options: .drawsAfterEndLocation)
        ctx.restoreGState()
        stroke(shape, weight, ink ?? look.ink)
    }

    private func stroke(_ shape: CGPath, _ width: CGFloat, _ color: CGColor) {
        ctx.addPath(shape)
        ctx.setStrokeColor(color)
        ctx.setLineWidth(width)
        ctx.strokePath()
    }

    private func clipped(to shape: CGPath, _ draw: () -> Void) {
        ctx.saveGState()
        ctx.addPath(shape)
        ctx.clip()
        draw()
        ctx.restoreGState()
    }

    private func curve(_ a: CGPoint, _ c: CGPoint, _ b: CGPoint) -> CGPath {
        path { $0.move(to: a); $0.addQuadCurve(to: b, control: c) }
    }

    private func turned(_ angle: CGFloat, about point: CGPoint, _ draw: () -> Void) {
        ctx.saveGState()
        ctx.translateBy(x: point.x, y: point.y)
        ctx.rotate(by: angle)
        ctx.translateBy(x: -point.x, y: -point.y)
        draw()
        ctx.restoreGState()
    }

    // MARK: The whole animal

    func paint() {
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        // Quick push forward, slower pull back.
        let push = sin(phase + 0.45 * sin(phase))
        let bounce = abs(sin(phase)) * 1.3
        let lean = -0.05 - 0.05 * push

        turned(lean * 0.5, about: .zero) { ctx.translateBy(x: 0, y: bounce); tail() }
        foot(phase + .pi, x: -4.4)
        foot(phase, x: 4.6)
        ctx.saveGState()
        ctx.translateBy(x: 0, y: bounce)
        turned(lean, about: p(0, 4)) {
            body()
            let hands = broom(push)
            arm(from: p(7, 16.5), to: hands.upper, bend: p(0.5, -2.5))
            arm(from: p(-5.5, 16), to: hands.lower, bend: p(0, -4.5))
            scarfEnds(push)
            scarfBand()
            // The head lags a little behind the body.
            turned(0.045 * sin(phase - 0.9) - lean * 0.6, about: p(1, 22)) {
                ctx.translateBy(x: 1.5, y: 31.6)
                ctx.scaleBy(x: 0.93, y: 0.93)
                head(push)
            }
        }
        ctx.restoreGState()
    }

    private func foot(_ a: CGFloat, x: CGFloat) {
        let lift = max(0, sin(a)) * 3.2
        let at = p(x + cos(a) * 2.6, 2.2 + lift)
        let color: (CGColor, CGColor)
        switch animal {
        case .raccoon, .deer: color = (look.mark, look.mark)
        case .cat: color = (look.pale, look.pale)
        case .bear: color = (look.fur, look.mark)
        }
        solid(oval(at.x, at.y, animal == .bear ? 5.4 : 4.8, 3, turn: lift * 0.05), color.0, color.1)
    }

    /// A round tummy in a knitted sweater.
    private func body() {
        let w: CGFloat = animal == .bear ? 13.4 : 12.2
        let shape = path {
            $0.move(to: p(0, 23))
            $0.addCurve(to: p(w, 9.6), control1: p(w * 0.72, 23), control2: p(w, 16))
            $0.addCurve(to: p(0, 2.2), control1: p(w, 4.2), control2: p(w * 0.62, 2.2))
            $0.addCurve(to: p(-w, 9.6), control1: p(-w * 0.62, 2.2), control2: p(-w, 4.2))
            $0.addCurve(to: p(0, 23), control1: p(-w, 16), control2: p(-w * 0.72, 23))
        }
        solid(shape, look.light, look.fur)
        clipped(to: shape) {
            let wool = path {
                $0.move(to: p(-20, 30))
                $0.addLine(to: p(-20, 7.4))
                $0.addQuadCurve(to: p(20, 7.4), control: p(0, 3.4))
                $0.addLine(to: p(20, 30))
            }
            fill(wool, look.sweater)
            // Soft shade on the far side of the tummy
            fill(path { $0.addPath(oval(-w - 1, 12, 5.4, 14)) }, rgb(0x5A3A2A, 0.1))
            // One knitted band of little hearts or stars, simple enough to read when small
            stroke(curve(p(-20, 15.6), p(0, 11.6), p(20, 15.6)), 0.8, look.knit)
            stroke(curve(p(-20, 10.8), p(0, 6.8), p(20, 10.8)), 0.8, look.knit)
            for i in -3 ... 3 {
                let x = CGFloat(i) * 3.6, y = 11.2 + x * x * 0.012
                stroke(path { $0.move(to: p(x - 1.1, y + 0.9)); $0.addLine(to: p(x, y - 0.7)); $0.addLine(to: p(x + 1.1, y + 0.9)) }, 0.85, look.knit)
            }
            // Ribbed hem
            stroke(curve(p(-20, 8), p(0, 4), p(20, 8)), 2, look.sweater)
            stroke(curve(p(-20, 7.2), p(0, 3.2), p(20, 7.2)), 0.7, rgb(0x5A3A2A, 0.28))
        }
        stroke(shape, weight, look.ink)
    }

    private func arm(from a: CGPoint, to b: CGPoint, bend: CGPoint) {
        let c = p((a.x + b.x) / 2 + bend.x, (a.y + b.y) / 2 + bend.y)
        let line = curve(a, c, b)
        stroke(line, 6.6, look.ink)
        stroke(line, 4.9, look.sweater)
        solid(oval(b.x, b.y, 2.7, 2.6), animal == .raccoon || animal == .deer ? look.mark : look.light,
              animal == .raccoon || animal == .deer ? look.mark : look.fur)
        // Cuff, just short of the paw
        let u = p(c.x * 0.3 + b.x * 0.7, c.y * 0.3 + b.y * 0.7)
        fill(oval(u.x, u.y, 1.3, 2.4, turn: atan2(b.y - c.y, b.x - c.x)), look.knit)
    }

    private func broom(_ push: CGFloat) -> (upper: CGPoint, lower: CGPoint) {
        let angle = 0.74 + 0.2 * push
        let grip = p(11 + 1.2 * push, 17.5)
        let along = p(sin(angle), -cos(angle))
        func at(_ d: CGFloat) -> CGPoint { p(grip.x + along.x * d, grip.y + along.y * d) }
        stroke(path { $0.move(to: at(-9)); $0.addLine(to: at(12)) }, 3.1, rgb(0x5B3517))
        stroke(path { $0.move(to: at(-9)); $0.addLine(to: at(12)) }, 1.7, rgb(0xC58A4E))

        ctx.saveGState()
        ctx.translateBy(x: at(11).x, y: at(11).y)
        ctx.rotate(by: angle)
        let drag = -2.4 * cos(phase + 0.45 * sin(phase))       // bristles trail behind the stroke
        let straw = path {
            $0.move(to: p(-2.2, 1))
            $0.addLine(to: p(2.2, 1))
            $0.addCurve(to: p(5.4 + drag, -10), control1: p(3.4, -2), control2: p(5 + drag * 0.4, -6))
            $0.addQuadCurve(to: p(-5.4 + drag, -10), control: p(drag, -11.8))
            $0.addCurve(to: p(-2.2, 1), control1: p(-5 + drag * 0.4, -6), control2: p(-3.4, -2))
        }
        solid(straw, rgb(0xFFDB83), rgb(0xE5A63F), ink: rgb(0x7A4A17))
        for s in [-1.0, -0.35, 0.35, 1.0] as [CGFloat] {
            stroke(curve(p(s * 1.4, -2.6), p(s * 2.6, -6), p(s * 3.3 + drag, -9.4)), 0.6, rgb(0xB97A25))
        }
        let band = CGPath(roundedRect: CGRect(x: -2.9, y: -2.3, width: 5.8, height: 2.6), cornerWidth: 1, cornerHeight: 1, transform: nil)
        solid(band, look.scarf, look.scarf)
        ctx.restoreGState()
        return (at(-5.5), at(2.5))
    }

    // MARK: Scarf

    private func scarfEnds(_ push: CGFloat) {
        for (reach, drop, late) in [(13, 5.5, 0.0), (10.5, 8.5, 0.8)] as [(CGFloat, CGFloat, CGFloat)] {
            let wave = 1.8 * sin(phase - late)
            let ribbon = path {
                $0.move(to: p(-6, 22.6))
                $0.addCurve(to: p(-6 - reach, 22 - drop + 2.4 + wave), control1: p(-10, 24 + wave * 0.4), control2: p(-3 - reach, 20 - wave))
                $0.addLine(to: p(-7 - reach + 1, 22 - drop - 2 + wave))
                $0.addCurve(to: p(-5, 18.6), control1: p(-2 - reach, 16 - wave), control2: p(-9, 19 + wave * 0.4))
            }
            solid(ribbon, look.scarf, look.scarf)
            clipped(to: ribbon) {
                stroke(path { $0.move(to: p(-4 - reach + 1, 26)); $0.addLine(to: p(-4 - reach, 8)) }, 1.4, look.stripe)
            }
        }
    }

    private func scarfBand() {
        let band = path {
            $0.move(to: p(-8.4, 22.4))
            $0.addQuadCurve(to: p(9.6, 22.2), control: p(1, 17.6))
            $0.addQuadCurve(to: p(9.2, 18), control: p(11.4, 20))
            $0.addQuadCurve(to: p(-8, 18.4), control: p(1, 13))
            $0.addQuadCurve(to: p(-8.4, 22.4), control: p(-10.2, 20.4))
        }
        solid(band, look.scarf, look.scarf)
        clipped(to: band) {
            for x in [-4.4, 0.8, 6] as [CGFloat] {
                stroke(path { $0.move(to: p(x - 0.6, 24)); $0.addLine(to: p(x + 0.4, 13)) }, 1.4, look.stripe)
            }
        }
    }

    // MARK: Tail

    private func tail() {
        let wag = sin(phase - 0.6)
        switch animal {
        case .raccoon, .cat:
            let slim = animal == .cat
            let a = p(-6, 8), b = p(slim ? -25 : -24, slim ? 0 : 2), c = p(slim ? -26 : -27, slim ? 20 : 22)
            let d = p((slim ? -17 : -20) + wag * 2.6, (slim ? 33 : 33) + wag)
            func spot(_ t: CGFloat) -> CGPoint {
                let u = 1 - t
                let k = (u * u * u, 3 * u * u * t, 3 * u * t * t, t * t * t)
                return p(k.0 * a.x + k.1 * b.x + k.2 * c.x + k.3 * d.x, k.0 * a.y + k.1 * b.y + k.2 * c.y + k.3 * d.y)
            }
            func thick(_ t: CGFloat) -> CGFloat {
                slim ? 2.5 : 2.6 + 3.8 * pow(sin(min(1, t * 0.95 + 0.08) * .pi), 0.8)
            }
            let steps = 90
            for i in 0 ... steps { let t = CGFloat(i) / CGFloat(steps), s = spot(t), r = thick(t) + weight; fill(oval(s.x, s.y, r, r), look.ink) }
            for i in 0 ... steps {
                let t = CGFloat(i) / CGFloat(steps), s = spot(t), r = thick(t)
                let banded = slim ? (t > 0.88 ? look.pale : (Int(t * 9) % 2 == 1 ? look.mark : look.fur))
                                  : (Int(t * 7) % 2 == 1 || t > 0.86 ? look.mark : look.light)
                fill(oval(s.x, s.y, r, r), banded)
            }
        case .bear:
            solid(oval(-11.4, 7.5, 3.4, 3.3), look.light, look.fur)
        case .deer:
            let shape = path {
                $0.move(to: p(-7, 9))
                $0.addQuadCurve(to: p(-15, 17 + wag * 1.4), control: p(-14.5, 8))
                $0.addQuadCurve(to: p(-6.5, 14), control: p(-9.5, 18))
            }
            solid(shape, look.pale, look.pale)
        }
    }

    // MARK: Head, centred on (0, 0) and turned a little to the right

    private func head(_ push: CGFloat) {
        ears()
        // One soft, wide shape with full cheeks
        let w: CGFloat = animal == .deer ? 12.6 : (animal == .bear ? 15 : 15.4)
        let skull = path {
            $0.move(to: p(0, 11.6))
            $0.addCurve(to: p(w, -2.6), control1: p(w * 0.62, 11.6), control2: p(w * 0.94, 5.4))
            $0.addCurve(to: p(0.6, -11.6), control1: p(w * 1.04, -8.6), control2: p(w * 0.6, -11.6))
            $0.addCurve(to: p(-w, -2.6), control1: p(-w * 0.6, -11.6), control2: p(-w * 1.04, -8.6))
            $0.addCurve(to: p(0, 11.6), control1: p(-w * 0.94, 5.4), control2: p(-w * 0.62, 11.6))
            $0.closeSubpath()
        }
        solid(skull, look.light, look.fur)
        clipped(to: skull) {
            markings()
            for x in [-8.4, 11.4] as [CGFloat] { fill(oval(x, -4.8, 2.7, 1.9), rgb(0xE5826E, 0.4)) }     // rosy cheeks
        }
        stroke(skull, weight, look.ink)
        if animal == .bear { hat(push) }
        if animal == .deer {                                             // a tuft of hair
            solid(path {
                $0.move(to: p(-2.6, 10.6))
                $0.addQuadCurve(to: p(1.6, 14.4), control: p(-2, 14.2))
                $0.addQuadCurve(to: p(3.6, 10.6), control: p(4.8, 12.6))
                $0.addQuadCurve(to: p(-2.6, 10.6), control: p(0.4, 8.8))
            }, look.fur, look.mark)
        }
        face()
    }

    private func ears() {
        let pink = rgb(0xE9A999)
        let flop = 0.04 * sin(phase - 1.2)
        for side in [-1, 1] as [CGFloat] {
            turned(flop * side, about: p(side * 9, 5)) {
                switch animal {
                case .raccoon, .bear:
                    let r: CGFloat = animal == .bear ? 4.6 : 4.3
                    solid(oval(side * 10.2, 8.4, r, r), look.light, look.fur)
                    fill(oval(side * 10, 8, r * 0.55, r * 0.55), animal == .bear ? look.pale : look.mark)
                case .cat:
                    // Low, wide ears with round tips
                    func ear(_ k: CGFloat) -> CGPath {
                        path {
                            $0.move(to: p(side * (8.4 - 5 * k), 5 + 5 * k))
                            $0.addCurve(to: p(side * (8.4 + 4.6 * k), 5 + 8.6 * k), control1: p(side * (8.4 - 1 * k), 5 + 9 * k),
                                        control2: p(side * (8.4 + 3 * k), 5 + 11.4 * k))
                            $0.addCurve(to: p(side * (8.4 + 5.4 * k), 5 - 2.4 * k), control1: p(side * (8.4 + 6.4 * k), 5 + 5.6 * k),
                                        control2: p(side * (8.4 + 6.2 * k), 5 + 1 * k))
                            $0.closeSubpath()
                        }
                    }
                    solid(ear(1), look.light, look.fur)
                    fill(ear(0.55), pink)
                case .deer:
                    turned(side * -0.12, about: p(side * 11, 3)) {
                        solid(oval(side * 15, 3.6, 5.2, 3, turn: side * 0.16), look.light, look.fur)
                        fill(oval(side * 15, 3.4, 3.2, 1.5, turn: side * 0.16), pink)
                    }
                }
            }
        }
        if animal == .deer { antlers() }
    }

    private func antlers() {
        let bulbs = [0xD9604F, 0xEDB94C, 0x6FA97A, 0x7FA6C9]
        for side in [-1, 1] as [CGFloat] {
            let beam = path {
                $0.move(to: p(side * 4.6, 9))
                $0.addQuadCurve(to: p(side * 10.6, 22), control: p(side * 5.4, 17))
                $0.move(to: p(side * 7, 16))
                $0.addQuadCurve(to: p(side * 14.6, 17), control: p(side * 11, 14.6))
            }
            stroke(beam, 5, look.ink)
            stroke(beam, 3.4, rgb(0xC9A27A))
            for (i, at) in [p(side * 10.6, 22), p(side * 14.6, 17), p(side * 6, 13.4)].enumerated() {
                // Fairy lights that take turns to glow, once per loop so it stays seamless
                let lit = 0.5 + 0.5 * sin(phase + CGFloat(i) * 1.57 + (side > 0 ? 0.8 : 0))
                let color = bulbs[(i + (side > 0 ? 2 : 0)) % 4]
                fill(oval(at.x, at.y, 4, 4), rgb(color, 0.28 * lit))
                solid(oval(at.x, at.y, 1.9, 1.9), rgb(color), rgb(color))
                fill(oval(at.x - 0.6, at.y + 0.6, 0.55, 0.55), rgb(0xFFFFFF, 0.9))
            }
        }
    }

    private func markings() {
        switch animal {
        case .raccoon:
            fill(oval(3, -7.6, 10.5, 6.6), look.pale)
            fill(oval(2.4, 4.4, 14, 3.4), look.pale)                              // brow, then one soft mask
            fill(oval(-5, -0.9, 6.4, 4.1, turn: 0.32), look.mark)
            fill(oval(9.6, -0.9, 6, 4.1, turn: -0.32), look.mark)
            fill(oval(2.4, 6.6, 2.4, 7), look.fur)
            fill(oval(2.8, -5.8, 4.6, 3.8), look.pale)
        case .cat:
            for (x, tall) in [(-1.4, 2.6), (2.2, 3.4), (5.8, 2.6)] as [(CGFloat, CGFloat)] {
                stroke(path { $0.move(to: p(x, 11.6)); $0.addLine(to: p(x * 0.9 + 0.2, 9.6 - tall)) }, 1.8, look.mark)
            }
            for y in [-0.6, -3.8] as [CGFloat] {
                stroke(curve(p(-16, y + 0.8), p(-13.6, y + 0.6), p(-11.8, y)), 1.5, look.mark)
            }
            fill(oval(2.8, -6.6, 6.6, 4.8), look.pale)
        case .bear:
            fill(oval(2.8, -5, 6.4, 4.8), look.pale)
        case .deer:
            fill(oval(2.6, -6.8, 6.6, 5.4), look.pale)
            for (x, y) in [(-5.6, 5.8), (-3, 7.8), (8, 6.4)] as [(CGFloat, CGFloat)] { fill(oval(x, y, 0.95, 0.95), look.pale) }
        }
    }

    /// The bear's woolly hat, with a pompom that swings.
    private func hat(_ push: CGFloat) {
        let hat = path {
            $0.move(to: p(-11.6, 6.4))
            $0.addCurve(to: p(0.5, 17.4), control1: p(-11, 13), control2: p(-6.5, 17.4))
            $0.addCurve(to: p(12, 6.4), control1: p(7, 17.4), control2: p(11.4, 13))
            $0.addQuadCurve(to: p(-11.6, 6.4), control: p(0, 10))
        }
        solid(oval(0.5 - push * 0.7, 19.4, 3.8, 3.6), rgb(0xF8F3E8), rgb(0xE2DACB))
        solid(hat, look.scarf, look.scarf)
        clipped(to: hat) {                                              // ribs
            for x in [-7, -3.2, 0.6, 4.4, 8.2] as [CGFloat] { stroke(curve(p(x, 6), p(x * 0.95, 13), p(x * 0.45, 19)), 0.7, rgb(0x2D3F55, 0.25)) }
        }
        let brim = curve(p(-11.6, 6.6), p(0, 10.4), p(12, 6.6))
        stroke(brim, 6, look.ink)
        stroke(brim, 3.9, look.stripe)
    }

    /// Dot eyes, a round nose and a small smile.
    private func face() {
        let dark = rgb(0x3A2C26)
        for x in [-3.6, 8.6] as [CGFloat] {
            if blinking {
                stroke(curve(p(x - 1.6, -0.4), p(x, -1.8), p(x + 1.6, -0.4)), 1, animal == .raccoon ? look.pale : dark)
            } else {
                fill(oval(x, -0.6, 1.45, 1.75), animal == .raccoon ? rgb(0x231B19) : dark)
                fill(oval(x + 0.4, 0.1, 0.5, 0.5), rgb(0xFFFFFF, 0.95))
            }
        }
        let size: (CGFloat, CGFloat) = animal == .cat ? (1.4, 1) : (animal == .raccoon ? (1.9, 1.4) : (2.5, 1.8))
        fill(oval(2.8, -3.6, size.0, size.1), animal == .cat ? rgb(0xD98577) : dark)
        fill(oval(2.3, -3.1, size.0 * 0.32, size.1 * 0.24), rgb(0xFFFFFF, 0.5))
        let lip = -3.6 - size.1
        stroke(path {
            $0.move(to: p(2.8, lip))
            $0.addLine(to: p(2.8, lip - 1.2))
            $0.move(to: p(0.2, lip - 1.4))
            $0.addQuadCurve(to: p(2.8, lip - 1.2), control: p(1.5, lip - 2.9))
            $0.addQuadCurve(to: p(5.4, lip - 1.4), control: p(4.1, lip - 2.9))
        }, 0.8, dark)
        if animal == .cat {
            for (x, side) in [(-5, -1), (10.6, 1)] as [(CGFloat, CGFloat)] {
                for (from, to) in [(-5, -4.4), (-6.6, -7)] as [(CGFloat, CGFloat)] {
                    stroke(path { $0.move(to: p(x, from)); $0.addLine(to: p(x + side * 5.4, to)) }, 0.45, look.ink)
                }
            }
        }
    }
}
