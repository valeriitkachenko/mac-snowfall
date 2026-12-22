import AppKit

enum Animal: Int, CaseIterable {
    case raccoon, cat, bear, deer
    var title: String { ["Raccoon", "Cat", "Bear", "Deer"][rawValue] }
}

/// A little animal with a broom. It pops up at one end of a window's top edge,
/// sweeps its way across and drops out of sight at the other end.
final class Sweeper {
    private enum Stage { case rising, sweeping, sinking, done }

    let animal: Animal
    let layer = CALayer()
    private let puffs = CAEmitterLayer()
    private let goesRight: Bool
    private let size: CGFloat
    private var stage = Stage.rising
    private var x: CGFloat
    private var lift: CGFloat = 0          // 0 hidden, 1 standing
    private var time: Double = 0

    var isDone: Bool { stage == .done }

    init(_ animal: Animal, width: CGFloat = 200, goesRight: Bool = true, size: CGFloat = 1) {
        self.animal = animal
        self.goesRight = goesRight
        self.size = size
        x = goesRight ? 24 : width - 24
        let art = AnimalArt.art
        layer.bounds = CGRect(origin: .zero, size: art.size)
        layer.anchorPoint = CGPoint(x: -art.minX / art.width, y: -art.minY / art.height)
        layer.contentsScale = AnimalArt.pixels

        // Snow thrown up by the broom. The system animates it, so it costs us nothing.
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
        puffs.emitterCells = [puff]
        puffs.emitterPosition = CGPoint(x: AnimalArt.broomReach - art.minX - 2, y: 2 - art.minY)
        puffs.emitterShape = .point
        puffs.birthRate = 0
        layer.addSublayer(puffs)
    }

    /// Moves on by `dt` seconds. `sweep` clears a stretch of the window's edge and
    /// returns how much snow was there. `floor` is the height of the edge.
    func tick(_ dt: CGFloat, width: CGFloat, floor: CGFloat, upsideDown: Bool,
              sweep: (ClosedRange<CGFloat>) -> CGFloat) {
        time += Double(dt)
        let way: CGFloat = goesRight ? 1 : -1
        switch stage {
        case .rising:
            lift = min(1, lift + dt / 0.55)
            if lift == 1 { stage = .sweeping }
        case .sweeping:
            // Wide windows get a brisker walk, so a visit never drags on.
            let step = max(38, width / 24) * dt
            x += way * step
            let end = goesRight ? width - 24 : 24
            let finished = (end - x) * way <= 0
            if finished { x = end; stage = .sinking }
            // Clear everything up to the broom, and the corner at the very end.
            let tip = x + way * (finished ? 60 : AnimalArt.broomReach * size)
            let ahead = sweep(min(tip, x - way * 50) ... max(tip, x - way * 50))
            puffs.birthRate = ahead > 0.5 && !finished ? 1 : 0
        case .sinking:
            lift = max(0, lift - dt / 0.45)
            if lift == 0 { stage = .done }
        case .done:
            return
        }

        // Spring up a little too far, then settle.
        let t = lift - 1
        let eased = stage == .rising ? 1 + 2.4 * t * t * t + 1.4 * t * t : lift * lift
        let hidden = (1 - eased) * (AnimalArt.art.maxY + 2) * size
        layer.position = CGPoint(x: x, y: upsideDown ? floor + max(0, hidden) : floor - max(0, hidden))
        layer.setAffineTransform(CGAffineTransform(scaleX: way * size, y: upsideDown ? -size : size))
        layer.contents = AnimalArt.frame(animal, at: time)
    }
}
