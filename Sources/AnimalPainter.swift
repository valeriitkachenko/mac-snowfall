import CoreGraphics

/// Paints one frame of an animal. The head is in AnimalPainter+Head.swift.
struct AnimalPainter {
    let context: CGContext
    let animal: Animal
    /// Position in the sweeping loop, from 0 to 2π.
    let phase: CGFloat
    let isBlinking: Bool

    var palette: AnimalPalette { .of(animal) }

    /// From -1 to 1: a quick push forward, then a slower pull back.
    private var push: CGFloat { sin(phase + 0.45 * sin(phase)) }

    func paint() {
        context.setLineCap(.round)
        context.setLineJoin(.round)
        let bounce = abs(sin(phase)) * 1.3
        let lean = -0.05 - 0.05 * push

        rotated(by: lean * 0.5, about: .zero) {
            context.translateBy(x: 0, y: bounce)
            paintTail()
        }
        paintFoot(x: -4.4, stride: phase + .pi)
        paintFoot(x: 4.6, stride: phase)

        context.saveGState()
        context.translateBy(x: 0, y: bounce)
        rotated(by: lean, about: at(0, 4)) {
            paintBody()
            let hands = paintBroom()
            paintArm(from: at(7, 16.5), to: hands.upper, bend: at(0.5, -2.5))
            paintArm(from: at(-5.5, 16), to: hands.lower, bend: at(0, -4.5))
            paintScarfEnds()
            paintScarf()
            let headLag = 0.045 * sin(phase - 0.9) - lean * 0.6
            rotated(by: headLag, about: at(1, 22)) {
                context.translateBy(x: 1.5, y: 31.6)
                context.scaleBy(x: 0.93, y: 0.93)
                paintHead(pompomSwing: push)
            }
        }
        context.restoreGState()
    }

    // MARK: Body

    private func paintFoot(x: CGFloat, stride: CGFloat) {
        let lift = max(0, sin(stride)) * 3.2
        let foot = ellipse(x + cos(stride) * 2.6, 2.2 + lift, animal == .bear ? 5.4 : 4.8, 3, angle: lift * 0.05)
        switch animal {
        case .raccoon, .deer: shade(foot, palette.markings, palette.markings)
        case .cat: shade(foot, palette.paleFur, palette.paleFur)
        case .bear: shade(foot, palette.shadedFur, palette.markings)
        }
    }

    private func paintBody() {
        let halfWidth: CGFloat = animal == .bear ? 13.4 : 12.2
        let tummy = shape {
            $0.move(to: at(0, 23))
            $0.addCurve(to: at(halfWidth, 9.6), control1: at(halfWidth * 0.72, 23), control2: at(halfWidth, 16))
            $0.addCurve(to: at(0, 2.2), control1: at(halfWidth, 4.2), control2: at(halfWidth * 0.62, 2.2))
            $0.addCurve(to: at(-halfWidth, 9.6), control1: at(-halfWidth * 0.62, 2.2), control2: at(-halfWidth, 4.2))
            $0.addCurve(to: at(0, 23), control1: at(-halfWidth, 16), control2: at(-halfWidth * 0.72, 23))
        }
        shade(tummy, palette.lightFur, palette.shadedFur)
        clipped(to: tummy) { paintSweater(bodyHalfWidth: halfWidth) }
        outline(tummy)
    }

    private func paintSweater(bodyHalfWidth: CGFloat) {
        let sweater = shape {
            $0.move(to: at(-20, 30))
            $0.addLine(to: at(-20, 7.4))
            $0.addQuadCurve(to: at(20, 7.4), control: at(0, 3.4))
            $0.addLine(to: at(20, 30))
        }
        fill(sweater, palette.sweater)
        let farSide = ellipse(-bodyHalfWidth - 1, 12, 5.4, 14)
        fill(farSide, .hex(0x5A3A2A, alpha: 0.1))

        paintKnittedBand()

        stroke(curve(at(-20, 8), at(0, 4), at(20, 8)), 2, palette.sweater)
        stroke(curve(at(-20, 7.2), at(0, 3.2), at(20, 7.2)), 0.7, .hex(0x5A3A2A, alpha: 0.28))
    }

    private func paintKnittedBand() {
        stroke(curve(at(-20, 15.6), at(0, 11.6), at(20, 15.6)), 0.8, palette.sweaterPattern)
        stroke(curve(at(-20, 10.8), at(0, 6.8), at(20, 10.8)), 0.8, palette.sweaterPattern)
        for index in -3 ... 3 {
            let x = CGFloat(index) * 3.6
            let y = 11.2 + x * x * 0.012
            let stitch = shape {
                $0.move(to: at(x - 1.1, y + 0.9))
                $0.addLine(to: at(x, y - 0.7))
                $0.addLine(to: at(x + 1.1, y + 0.9))
            }
            stroke(stitch, 0.85, palette.sweaterPattern)
        }
    }

    private func paintArm(from shoulder: CGPoint, to hand: CGPoint, bend: CGPoint) {
        let elbow = at((shoulder.x + hand.x) / 2 + bend.x, (shoulder.y + hand.y) / 2 + bend.y)
        let arm = curve(shoulder, elbow, hand)
        stroke(arm, 6.6, palette.outline)
        stroke(arm, 4.9, palette.sweater)

        let paw = ellipse(hand.x, hand.y, 2.7, 2.6)
        switch animal {
        case .raccoon, .deer: shade(paw, palette.markings, palette.markings)
        case .cat, .bear: shade(paw, palette.lightFur, palette.shadedFur)
        }

        let wrist = at(elbow.x * 0.3 + hand.x * 0.7, elbow.y * 0.3 + hand.y * 0.7)
        let forearmAngle = atan2(hand.y - elbow.y, hand.x - elbow.x)
        fill(ellipse(wrist.x, wrist.y, 1.3, 2.4, angle: forearmAngle), palette.sweaterPattern)
    }

    // MARK: Broom

    /// Returns where the hands hold the handle.
    private func paintBroom() -> (upper: CGPoint, lower: CGPoint) {
        let angle = 0.74 + 0.2 * push
        let grip = at(11 + 1.2 * push, 17.5)
        func alongHandle(_ distance: CGFloat) -> CGPoint {
            at(grip.x + sin(angle) * distance, grip.y - cos(angle) * distance)
        }
        let handle = line(alongHandle(-9), alongHandle(12))
        stroke(handle, 3.1, .hex(0x5B3517))
        stroke(handle, 1.7, .hex(0xC58A4E))

        context.saveGState()
        context.translateBy(x: alongHandle(11).x, y: alongHandle(11).y)
        context.rotate(by: angle)
        paintBristles()
        context.restoreGState()
        return (alongHandle(-5.5), alongHandle(2.5))
    }

    private func paintBristles() {
        let trail = -2.4 * cos(phase + 0.45 * sin(phase))
        let straw = shape {
            $0.move(to: at(-2.2, 1))
            $0.addLine(to: at(2.2, 1))
            $0.addCurve(to: at(5.4 + trail, -10), control1: at(3.4, -2), control2: at(5 + trail * 0.4, -6))
            $0.addQuadCurve(to: at(-5.4 + trail, -10), control: at(trail, -11.8))
            $0.addCurve(to: at(-2.2, 1), control1: at(-5 + trail * 0.4, -6), control2: at(-3.4, -2))
        }
        shade(straw, .hex(0xFFDB83), .hex(0xE5A63F), outline: .hex(0x7A4A17))
        for spread in [-1, -0.35, 0.35, 1] as [CGFloat] {
            let strand = curve(at(spread * 1.4, -2.6), at(spread * 2.6, -6), at(spread * 3.3 + trail, -9.4))
            stroke(strand, 0.6, .hex(0xB97A25))
        }
        let binding = CGPath(roundedRect: CGRect(x: -2.9, y: -2.3, width: 5.8, height: 2.6),
                             cornerWidth: 1, cornerHeight: 1, transform: nil)
        shade(binding, palette.scarf, palette.scarf)
    }

    // MARK: Scarf

    private func paintScarfEnds() {
        paintScarfEnd(length: 13, drop: 5.5, delay: 0)
        paintScarfEnd(length: 10.5, drop: 8.5, delay: 0.8)
    }

    private func paintScarfEnd(length: CGFloat, drop: CGFloat, delay: CGFloat) {
        let wave = 1.8 * sin(phase - delay)
        let ribbon = shape {
            $0.move(to: at(-6, 22.6))
            $0.addCurve(to: at(-6 - length, 24.4 - drop + wave),
                        control1: at(-10, 24 + wave * 0.4), control2: at(-3 - length, 20 - wave))
            $0.addLine(to: at(-6 - length, 20 - drop + wave))
            $0.addCurve(to: at(-5, 18.6),
                        control1: at(-2 - length, 16 - wave), control2: at(-9, 19 + wave * 0.4))
        }
        shade(ribbon, palette.scarf, palette.scarf)
        clipped(to: ribbon) {
            stroke(line(at(-3 - length, 26), at(-4 - length, 8)), 1.4, palette.scarfStripe)
        }
    }

    private func paintScarf() {
        let scarf = shape {
            $0.move(to: at(-8.4, 22.4))
            $0.addQuadCurve(to: at(9.6, 22.2), control: at(1, 17.6))
            $0.addQuadCurve(to: at(9.2, 18), control: at(11.4, 20))
            $0.addQuadCurve(to: at(-8, 18.4), control: at(1, 13))
            $0.addQuadCurve(to: at(-8.4, 22.4), control: at(-10.2, 20.4))
        }
        shade(scarf, palette.scarf, palette.scarf)
        clipped(to: scarf) {
            for x in [-4.4, 0.8, 6] as [CGFloat] {
                stroke(line(at(x - 0.6, 24), at(x + 0.4, 13)), 1.4, palette.scarfStripe)
            }
        }
    }

    // MARK: Tail

    private func paintTail() {
        let wag = sin(phase - 0.6)
        switch animal {
        case .raccoon:
            let spine = CubicCurve(start: at(-6, 8), control1: at(-24, 2), control2: at(-27, 22),
                                   end: at(-20 + wag * 2.6, 33 + wag))
            paintStripedTail(along: spine) { position in
                2.6 + 3.8 * pow(sin(min(1, position * 0.95 + 0.08) * .pi), 0.8)
            } color: { position in
                let isDarkRing = !Int(position * 7).isMultiple(of: 2) || position > 0.86
                return isDarkRing ? palette.markings : palette.lightFur
            }
        case .cat:
            let spine = CubicCurve(start: at(-6, 8), control1: at(-25, 0), control2: at(-26, 20),
                                   end: at(-17 + wag * 2.6, 33 + wag))
            paintStripedTail(along: spine) { _ in
                2.5
            } color: { position in
                if position > 0.88 { return palette.paleFur }
                return Int(position * 9).isMultiple(of: 2) ? palette.shadedFur : palette.markings
            }
        case .bear:
            shade(ellipse(-11.4, 7.5, 3.4, 3.3), palette.lightFur, palette.shadedFur)
        case .deer:
            let tail = shape {
                $0.move(to: at(-7, 9))
                $0.addQuadCurve(to: at(-15, 17 + wag * 1.4), control: at(-14.5, 8))
                $0.addQuadCurve(to: at(-6.5, 14), control: at(-9.5, 18))
            }
            shade(tail, palette.paleFur, palette.paleFur)
        }
    }

    /// Draws overlapping circles from the base of the tail (position 0) to its tip (position 1).
    private func paintStripedTail(along spine: CubicCurve, radius: (CGFloat) -> CGFloat,
                                  color: (CGFloat) -> CGColor) {
        let positions = (0 ... 90).map { CGFloat($0) / 90 }
        func paintCircles(extraRadius: CGFloat, color: (CGFloat) -> CGColor) {
            for position in positions {
                let center = spine.point(at: position)
                let size = radius(position) + extraRadius
                fill(ellipse(center.x, center.y, size, size), color(position))
            }
        }
        paintCircles(extraRadius: Self.outlineWidth) { _ in palette.outline }
        paintCircles(extraRadius: 0, color: color)
    }
}

private struct CubicCurve {
    let start, control1, control2, end: CGPoint

    func point(at position: CGFloat) -> CGPoint {
        let rest = 1 - position
        let weights = [rest * rest * rest, 3 * rest * rest * position,
                       3 * rest * position * position, position * position * position]
        return zip(weights, [start, control1, control2, end]).reduce(.zero) { sum, term in
            CGPoint(x: sum.x + term.0 * term.1.x, y: sum.y + term.0 * term.1.y)
        }
    }
}
