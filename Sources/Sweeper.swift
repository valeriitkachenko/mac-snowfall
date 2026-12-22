import QuartzCore

/// An animal with a broom. It pops up at one end of a window's top edge, sweeps its way
/// across and drops out of sight at the other end.
final class Sweeper {
    struct Edge {
        let width: CGFloat
        let height: CGFloat
        let isUpsideDown: Bool
    }

    private enum Stage { case rising, sweeping, sinking, done }

    private static let distanceFromEnds: CGFloat = 24
    private static let riseDuration: CGFloat = 0.55
    private static let sinkDuration: CGFloat = 0.45

    let layer = CALayer()
    private let kickedUpSnow = makeKickedUpSnow()
    private let animal: Animal
    private let direction: CGFloat
    private let scale: CGFloat

    private var stage = Stage.rising
    private var x: CGFloat
    /// From 0, out of sight, to 1, standing on the edge.
    private var rise: CGFloat = 0
    private var time = 0.0

    var isDone: Bool { stage == .done }

    init(_ animal: Animal, edgeWidth: CGFloat, goesRight: Bool, scale: CGFloat) {
        self.animal = animal
        self.scale = scale
        direction = goesRight ? 1 : -1
        x = goesRight ? Self.distanceFromEnds : edgeWidth - Self.distanceFromEnds
        let art = AnimalArt.bounds
        layer.bounds = CGRect(origin: .zero, size: art.size)
        layer.anchorPoint = CGPoint(x: -art.minX / art.width, y: -art.minY / art.height)
        layer.contentsScale = AnimalArt.pixelsPerPoint
        layer.addSublayer(kickedUpSnow)
    }

    /// `sweep` clears a stretch of the edge and returns how much snow was there.
    func advance(by seconds: CGFloat, along edge: Edge, sweep: (ClosedRange<CGFloat>) -> CGFloat) {
        time += Double(seconds)
        switch stage {
        case .rising:
            rise = min(1, rise + seconds / Self.riseDuration)
            if rise == 1 { stage = .sweeping }
        case .sweeping:
            walk(for: seconds, along: edge, sweep: sweep)
        case .sinking:
            rise = max(0, rise - seconds / Self.sinkDuration)
            if rise == 0 { stage = .done }
        case .done:
            return
        }
        pose(on: edge)
    }

    private func walk(for seconds: CGFloat, along edge: Edge, sweep: (ClosedRange<CGFloat>) -> CGFloat) {
        let brisknessOnWideWindows = edge.width / 24
        x += direction * max(38, brisknessOnWideWindows) * seconds
        let end = direction > 0 ? edge.width - Self.distanceFromEnds : Self.distanceFromEnds
        let hasArrived = (end - x) * direction <= 0
        if hasArrived {
            x = end
            stage = .sinking
        }
        let reachPastCorner: CGFloat = 60
        let broomTip = x + direction * (hasArrived ? reachPastCorner : AnimalArt.broomReach * scale)
        let behind = x - direction * 50
        let sweptSnow = sweep(min(broomTip, behind) ... max(broomTip, behind))
        kickedUpSnow.birthRate = sweptSnow > 0.5 && !hasArrived ? 1 : 0
    }

    private func pose(on edge: Edge) {
        let shownShare = stage == .rising ? springingUp(rise) : rise * rise
        let hidden = max(0, (1 - shownShare) * (AnimalArt.bounds.maxY + 2) * scale)
        layer.position = CGPoint(x: x, y: edge.isUpsideDown ? edge.height + hidden : edge.height - hidden)
        layer.setAffineTransform(CGAffineTransform(scaleX: direction * scale, y: edge.isUpsideDown ? -scale : scale))
        layer.contents = AnimalArt.frame(animal, at: time)
    }

    private func springingUp(_ progress: CGFloat) -> CGFloat {
        let remaining = progress - 1
        return 1 + 2.4 * remaining * remaining * remaining + 1.4 * remaining * remaining
    }

    private static func makeKickedUpSnow() -> CAEmitterLayer {
        let puff = CAEmitterCell()
        puff.contents = FlakeArt.soft[0]
        puff.contentsScale = FlakeArt.pixelsPerPoint
        puff.birthRate = 45
        puff.lifetime = 0.75
        puff.lifetimeRange = 0.25
        puff.velocity = 75
        puff.velocityRange = 45
        puff.emissionLongitude = .pi * 0.3
        puff.emissionRange = .pi * 0.22
        puff.yAcceleration = -190
        puff.scale = 0.12
        puff.scaleRange = 0.07
        puff.alphaSpeed = -1.1

        let emitter = CAEmitterLayer()
        emitter.emitterCells = [puff]
        emitter.emitterPosition = CGPoint(x: AnimalArt.broomReach - AnimalArt.bounds.minX - 2,
                                          y: 2 - AnimalArt.bounds.minY)
        emitter.emitterShape = .point
        emitter.birthRate = 0
        return emitter
    }
}
