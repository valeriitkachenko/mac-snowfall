import AppKit

/// A string of lights around the border of one window.
final class FairyLights {
    private struct HungLight {
        let bulb: CALayer
        let glow: CALayer
    }

    /// Everything that decides where the lights go, relative to the window.
    fileprivate struct Arrangement: Equatable {
        let size: CGSize
        let nearerWindows: [CGRect]
        let litSides: WindowSides
        /// Sides with no room for bulbs outside, such as at the edge of the screen.
        let crampedSides: WindowSides
    }

    let layer = CALayer()
    private let look: LightsLook
    private let art: FairyLightArt
    private let wire = CAShapeLayer()
    private let bulbs = CALayer()
    /// One layer for each kind of light, so the kinds can twinkle in turns.
    private let glowsByKind = (0 ..< FairyLightArt.kindCount).map { _ in CALayer() }
    private var lights: [HungLight] = []
    private var arrangement: Arrangement?

    private var reach: CGFloat { 3 + art.bulbSize.height * look.size.scale }

    init(look: LightsLook) {
        self.look = look
        art = .of(look.style)
        wire.fillColor = nil
        wire.strokeColor = art.wireColor
        wire.lineWidth = 1.1
        layer.addSublayer(wire)
        layer.addSublayer(bulbs)
        let twinkles = look.twinkle != .steady && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        for (kind, glows) in glowsByKind.enumerated() {
            // Fading each glow by itself spares the GPU an extra pass over the whole window.
            glows.allowsGroupOpacity = false
            if twinkles { glows.add(look.twinkle.animation(forKind: kind), forKey: "twinkle") }
            layer.addSublayer(glows)
        }
    }

    func place(on window: CGRect, behind nearerWindows: [CGRect], in host: SnowHost) {
        layer.position = CGPoint(x: window.minX - host.frame.minX, y: window.minY - host.frame.minY)
        if layer.superlayer !== host.lights { host.lights.addSublayer(layer) }

        let surroundings = window.insetBy(dx: -reach, dy: -reach)
        let new = Arrangement(
            size: window.size,
            nearerWindows: nearerWindows.filter { $0.intersects(surroundings) }
                .map { $0.offsetBy(dx: -window.minX, dy: -window.minY) },
            litSides: look.sides,
            crampedSides: host.sidesCrossed(by: surroundings))
        guard new != arrangement else { return }
        arrangement = new
        hangWire(new)
        hangLights(new)
    }

    // MARK: Arranging

    private func hangWire(_ arrangement: Arrangement) {
        let border = WindowBorder(size: arrangement.size)
        let waveCount = lightCount(on: border)
        let steps = waveCount * 8
        let path = CGMutablePath()
        var isDrawing = false
        for step in 0 ... steps {
            let progress = CGFloat(step) / CGFloat(steps)
            let spot = border.spot(at: progress * border.length)
            let sag = 1.3 * cos(progress * CGFloat(waveCount) * 2 * .pi) * spot.straightness
            let point = spot.position.moved(sag + 0.5, along: arrangement.bulbDirection(at: spot))
            if !arrangement.litSides.contains(spot.side) || arrangement.isCovered(point) {
                isDrawing = false
            } else if isDrawing {
                path.addLine(to: point)
            } else {
                path.move(to: point)
                isDrawing = true
            }
        }
        wire.path = path
    }

    private func hangLights(_ arrangement: Arrangement) {
        let border = WindowBorder(size: arrangement.size)
        setLightCount(lightCount(on: border))
        for (index, light) in lights.enumerated() {
            let spot = border.spot(at: CGFloat(index) / CGFloat(lights.count) * border.length)
            let direction = arrangement.bulbDirection(at: spot)
            let socket = spot.position.moved(1.5, along: direction)
            let glowCenter = socket.moved(art.glowDistance * look.size.scale, along: direction)
            light.bulb.position = socket
            light.bulb.setAffineTransform(CGAffineTransform(rotationAngle: atan2(-direction.dx, direction.dy)))
            light.glow.position = glowCenter
            let isHidden = !arrangement.litSides.contains(spot.side) || arrangement.isCovered(glowCenter, margin: 4)
            light.bulb.isHidden = isHidden
            light.glow.isHidden = isHidden
        }
    }

    /// A multiple of the number of kinds, so they repeat evenly all the way round.
    private func lightCount(on border: WindowBorder) -> Int {
        let kinds = FairyLightArt.kindCount
        return kinds * max(1, Int((border.length / look.size.spacing / CGFloat(kinds)).rounded()))
    }

    private func setLightCount(_ count: Int) {
        while lights.count > count {
            let light = lights.removeLast()
            light.bulb.removeFromSuperlayer()
            light.glow.removeFromSuperlayer()
        }
        while lights.count < count { addLight() }
    }

    private func addLight() {
        let kind = lights.count % FairyLightArt.kindCount
        let bulb = makeLayer(art.lights[kind].bulb, size: art.bulbSize)
        bulb.anchorPoint = CGPoint(x: 0.5, y: 0)
        bulbs.addSublayer(bulb)
        let glow = makeLayer(art.lights[kind].glow, size: FairyLightArt.glowSize)
        glowsByKind[kind].addSublayer(glow)
        lights.append(HungLight(bulb: bulb, glow: glow))
    }

    private func makeLayer(_ picture: CGImage, size: CGSize) -> CALayer {
        let layer = CALayer()
        layer.contents = picture
        layer.bounds.size = CGSize(width: size.width * look.size.scale, height: size.height * look.size.scale)
        return layer
    }
}

private extension Twinkle {
    func animation(forKind kind: Int) -> CAAnimation {
        let steps = 80
        let animation = CAKeyframeAnimation(keyPath: "opacity")
        animation.values = (0 ... steps).map { brightness(at: Double($0) / Double(steps)) }
        animation.duration = period
        animation.timeOffset = period * Double(kind) / Double(FairyLightArt.kindCount)
        animation.repeatCount = .infinity
        animation.isRemovedOnCompletion = false
        return animation
    }
}

private extension SnowHost {
    func sidesCrossed(by area: CGRect) -> WindowSides {
        var sides: WindowSides = []
        if area.minX < frame.minX { sides.insert(.left) }
        if area.maxX > frame.maxX { sides.insert(.right) }
        if area.minY < frame.minY { sides.insert(.bottom) }
        if area.maxY > menuBarBottom { sides.insert(.top) }
        return sides
    }
}

private extension FairyLights.Arrangement {
    func bulbDirection(at spot: WindowBorder.Spot) -> CGVector {
        crampedSides.contains(spot.side) ? CGVector(dx: -spot.outward.dx, dy: -spot.outward.dy) : spot.outward
    }

    func isCovered(_ point: CGPoint, margin: CGFloat = 0) -> Bool {
        nearerWindows.contains { $0.insetBy(dx: -margin, dy: -margin).contains(point) }
    }
}

private extension CGPoint {
    func moved(_ distance: CGFloat, along direction: CGVector) -> CGPoint {
        CGPoint(x: x + direction.dx * distance, y: y + direction.dy * distance)
    }
}
