import CoreGraphics

private let innerEarPink = CGColor.hex(0xE9A999)
private let faceInk = CGColor.hex(0x3A2C26)

/// The head is centred on (0, 0) and turned a little to the right.
extension AnimalPainter {
    func paintHead(pompomSwing: CGFloat) {
        paintEars()
        if animal == .deer { paintAntlers() }

        let skull = skullShape()
        shade(skull, palette.lightFur, palette.shadedFur)
        clipped(to: skull) {
            paintMarkings()
            for cheekX in [-8.4, 11.4] as [CGFloat] {
                fill(ellipse(cheekX, -4.8, 2.7, 1.9), .hex(0xE5826E, alpha: 0.4))
            }
        }
        outline(skull)

        if animal == .bear { paintWoollyHat(pompomSwing: pompomSwing) }
        if animal == .deer { paintTuftOfHair() }
        paintEyes()
        paintNoseAndMouth()
        if animal == .cat { paintWhiskers() }
    }

    private func skullShape() -> CGPath {
        let halfWidth: CGFloat = switch animal {
        case .raccoon, .cat: 15.4
        case .bear: 15
        case .deer: 12.6
        }
        return shape {
            $0.move(to: at(0, 11.6))
            $0.addCurve(to: at(halfWidth, -2.6),
                        control1: at(halfWidth * 0.62, 11.6), control2: at(halfWidth * 0.94, 5.4))
            $0.addCurve(to: at(0.6, -11.6),
                        control1: at(halfWidth * 1.04, -8.6), control2: at(halfWidth * 0.6, -11.6))
            $0.addCurve(to: at(-halfWidth, -2.6),
                        control1: at(-halfWidth * 0.6, -11.6), control2: at(-halfWidth * 1.04, -8.6))
            $0.addCurve(to: at(0, 11.6),
                        control1: at(-halfWidth * 0.94, 5.4), control2: at(-halfWidth * 0.62, 11.6))
            $0.closeSubpath()
        }
    }

    // MARK: Ears and antlers

    private func paintEars() {
        let flop = 0.04 * sin(phase - 1.2)
        for side in [-1, 1] as [CGFloat] {
            rotated(by: flop * side, about: at(side * 9, 5)) {
                switch animal {
                case .raccoon: paintRoundEar(side: side, radius: 4.3, inside: palette.markings)
                case .bear: paintRoundEar(side: side, radius: 4.6, inside: palette.paleFur)
                case .cat: paintPointedEar(side: side)
                case .deer: paintLongEar(side: side)
                }
            }
        }
    }

    private func paintRoundEar(side: CGFloat, radius: CGFloat, inside: CGColor) {
        shade(ellipse(side * 10.2, 8.4, radius, radius), palette.lightFur, palette.shadedFur)
        fill(ellipse(side * 10, 8, radius * 0.55, radius * 0.55), inside)
    }

    private func paintPointedEar(side: CGFloat) {
        func ear(scale: CGFloat) -> CGPath {
            func fromBase(_ x: CGFloat, _ y: CGFloat) -> CGPoint { at(side * (8.4 + x * scale), 5 + y * scale) }
            return shape {
                $0.move(to: fromBase(-5, 5))
                $0.addCurve(to: fromBase(4.6, 8.6), control1: fromBase(-1, 9), control2: fromBase(3, 11.4))
                $0.addCurve(to: fromBase(5.4, -2.4), control1: fromBase(6.4, 5.6), control2: fromBase(6.2, 1))
                $0.closeSubpath()
            }
        }
        shade(ear(scale: 1), palette.lightFur, palette.shadedFur)
        fill(ear(scale: 0.55), innerEarPink)
    }

    private func paintLongEar(side: CGFloat) {
        rotated(by: side * -0.12, about: at(side * 11, 3)) {
            shade(ellipse(side * 15, 3.6, 5.2, 3, angle: side * 0.16), palette.lightFur, palette.shadedFur)
            fill(ellipse(side * 15, 3.4, 3.2, 1.5, angle: side * 0.16), innerEarPink)
        }
    }

    private func paintAntlers() {
        for side in [-1, 1] as [CGFloat] {
            let antler = shape {
                $0.move(to: at(side * 4.6, 9))
                $0.addQuadCurve(to: at(side * 10.6, 22), control: at(side * 5.4, 17))
                $0.move(to: at(side * 7, 16))
                $0.addQuadCurve(to: at(side * 14.6, 17), control: at(side * 11, 14.6))
            }
            stroke(antler, 5, palette.outline)
            stroke(antler, 3.4, .hex(0xC9A27A))
            paintFairyLights(side: side)
        }
    }

    private func paintFairyLights(side: CGFloat) {
        let red = 0xD9604F, gold = 0xEDB94C, green = 0x6FA97A, blue = 0x7FA6C9
        let colors = side < 0 ? [red, gold, green] : [green, blue, red]
        let bulbs = [at(side * 10.6, 22), at(side * 14.6, 17), at(side * 6, 13.4)]
        for (index, (bulb, color)) in zip(bulbs, colors).enumerated() {
            let turn = CGFloat(index) * 1.57 + (side > 0 ? 0.8 : 0)
            let glow = 0.5 + 0.5 * sin(phase + turn)
            fill(ellipse(bulb.x, bulb.y, 4, 4), .hex(color, alpha: 0.28 * glow))
            shade(ellipse(bulb.x, bulb.y, 1.9, 1.9), .hex(color), .hex(color))
            fill(ellipse(bulb.x - 0.6, bulb.y + 0.6, 0.55, 0.55), .hex(0xFFFFFF, alpha: 0.9))
        }
    }

    // MARK: Fur markings

    private func paintMarkings() {
        switch animal {
        case .raccoon: paintRaccoonMask()
        case .cat: paintTabbyStripes()
        case .bear: fill(ellipse(2.8, -5, 6.4, 4.8), palette.paleFur)
        case .deer: paintFawnSpots()
        }
    }

    private func paintRaccoonMask() {
        let lowerFace = ellipse(3, -7.6, 10.5, 6.6)
        let brow = ellipse(2.4, 4.4, 14, 3.4)
        let leftPatch = ellipse(-5, -0.9, 6.4, 4.1, angle: 0.32)
        let rightPatch = ellipse(9.6, -0.9, 6, 4.1, angle: -0.32)
        let foreheadStripe = ellipse(2.4, 6.6, 2.4, 7)
        let muzzle = ellipse(2.8, -5.8, 4.6, 3.8)
        fill(lowerFace, palette.paleFur)
        fill(brow, palette.paleFur)
        fill(leftPatch, palette.markings)
        fill(rightPatch, palette.markings)
        fill(foreheadStripe, palette.shadedFur)
        fill(muzzle, palette.paleFur)
    }

    private func paintTabbyStripes() {
        for (x, length) in [(-1.4, 2.6), (2.2, 3.4), (5.8, 2.6)] as [(CGFloat, CGFloat)] {
            stroke(line(at(x, 11.6), at(x * 0.9 + 0.2, 9.6 - length)), 1.8, palette.markings)
        }
        for y in [-0.6, -3.8] as [CGFloat] {
            stroke(curve(at(-16, y + 0.8), at(-13.6, y + 0.6), at(-11.8, y)), 1.5, palette.markings)
        }
        let muzzle = ellipse(2.8, -6.6, 6.6, 4.8)
        fill(muzzle, palette.paleFur)
    }

    private func paintFawnSpots() {
        let muzzle = ellipse(2.6, -6.8, 6.6, 5.4)
        fill(muzzle, palette.paleFur)
        for (x, y) in [(-5.6, 5.8), (-3, 7.8), (8, 6.4)] as [(CGFloat, CGFloat)] {
            fill(ellipse(x, y, 0.95, 0.95), palette.paleFur)
        }
    }

    // MARK: On top of the head

    private func paintTuftOfHair() {
        let tuft = shape {
            $0.move(to: at(-2.6, 10.6))
            $0.addQuadCurve(to: at(1.6, 14.4), control: at(-2, 14.2))
            $0.addQuadCurve(to: at(3.6, 10.6), control: at(4.8, 12.6))
            $0.addQuadCurve(to: at(-2.6, 10.6), control: at(0.4, 8.8))
        }
        shade(tuft, palette.shadedFur, palette.markings)
    }

    private func paintWoollyHat(pompomSwing: CGFloat) {
        let pompom = ellipse(0.5 - pompomSwing * 0.7, 19.4, 3.8, 3.6)
        shade(pompom, .hex(0xF8F3E8), .hex(0xE2DACB))

        let hat = shape {
            $0.move(to: at(-11.6, 6.4))
            $0.addCurve(to: at(0.5, 17.4), control1: at(-11, 13), control2: at(-6.5, 17.4))
            $0.addCurve(to: at(12, 6.4), control1: at(7, 17.4), control2: at(11.4, 13))
            $0.addQuadCurve(to: at(-11.6, 6.4), control: at(0, 10))
        }
        shade(hat, palette.scarf, palette.scarf)
        clipped(to: hat) {
            for x in [-7, -3.2, 0.6, 4.4, 8.2] as [CGFloat] {
                let rib = curve(at(x, 6), at(x * 0.95, 13), at(x * 0.45, 19))
                stroke(rib, 0.7, .hex(0x2D3F55, alpha: 0.25))
            }
        }

        let brim = curve(at(-11.6, 6.6), at(0, 10.4), at(12, 6.6))
        stroke(brim, 6, palette.outline)
        stroke(brim, 3.9, palette.scarfStripe)
    }

    // MARK: Face

    private func paintEyes() {
        let hasDarkMask = animal == .raccoon
        for x in [-3.6, 8.6] as [CGFloat] {
            if isBlinking {
                let closedLid = curve(at(x - 1.6, -0.4), at(x, -1.8), at(x + 1.6, -0.4))
                stroke(closedLid, 1, hasDarkMask ? palette.paleFur : faceInk)
            } else {
                fill(ellipse(x, -0.6, 1.45, 1.75), hasDarkMask ? .hex(0x231B19) : faceInk)
                fill(ellipse(x + 0.4, 0.1, 0.5, 0.5), .hex(0xFFFFFF, alpha: 0.95))
            }
        }
    }

    private func paintNoseAndMouth() {
        let (noseWidth, noseHeight): (CGFloat, CGFloat) = switch animal {
        case .raccoon: (1.9, 1.4)
        case .cat: (1.4, 1)
        case .bear, .deer: (2.5, 1.8)
        }
        fill(ellipse(2.8, -3.6, noseWidth, noseHeight), animal == .cat ? .hex(0xD98577) : faceInk)
        fill(ellipse(2.3, -3.1, noseWidth * 0.32, noseHeight * 0.24), .hex(0xFFFFFF, alpha: 0.5))

        let lip = -3.6 - noseHeight
        let smile = shape {
            $0.move(to: at(2.8, lip))
            $0.addLine(to: at(2.8, lip - 1.2))
            $0.move(to: at(0.2, lip - 1.4))
            $0.addQuadCurve(to: at(2.8, lip - 1.2), control: at(1.5, lip - 2.9))
            $0.addQuadCurve(to: at(5.4, lip - 1.4), control: at(4.1, lip - 2.9))
        }
        stroke(smile, 0.8, faceInk)
    }

    private func paintWhiskers() {
        for (x, side) in [(-5, -1), (10.6, 1)] as [(CGFloat, CGFloat)] {
            stroke(line(at(x, -5), at(x + side * 5.4, -4.4)), 0.45, palette.outline)
            stroke(line(at(x, -6.6), at(x + side * 5.4, -7)), 0.45, palette.outline)
        }
    }
}
