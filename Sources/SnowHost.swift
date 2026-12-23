import QuartzCore

/// The layers of one display, from back to front. Frames are in screen coordinates.
struct SnowHost {
    let ground: CALayer
    let windowSnow = CALayer()
    let lights = CALayer()
    let animals = CALayer()

    let frame: CGRect
    let menuBarBottom: CGFloat

    func overlap(with window: CGRect) -> CGFloat {
        let shared = frame.intersection(window)
        return shared.isNull ? 0 : shared.width * shared.height
    }

    /// Snow is drawn above every window, so ground snow behind a window has to be cut away.
    func hideGround(behind windows: [CGRect]) {
        let strip = CGRect(x: frame.minX, y: frame.minY - 4, width: frame.width, height: 40)
        guard windows.contains(where: { $0.intersects(strip) }) else {
            ground.mask = nil
            return
        }
        let mask = CAShapeLayer()
        mask.path = .visiblePart(of: strip, behind: windows, relativeTo: frame.origin)
        ground.mask = mask
    }
}

extension [SnowHost] {
    func mostCovered(by window: CGRect) -> SnowHost? {
        self.max { $0.overlap(with: window) < $1.overlap(with: window) }
            .flatMap { $0.overlap(with: window) > 0 ? $0 : nil }
    }
}

extension CGPath {
    static func visiblePart(of area: CGRect, behind windows: [CGRect], relativeTo origin: CGPoint) -> CGPath {
        let toOrigin = { (rect: CGRect) in
            CGPath(rect: rect.offsetBy(dx: -origin.x, dy: -origin.y), transform: nil)
        }
        return windows.filter { $0.intersects(area) }
            .reduce(toOrigin(area)) { $0.subtracting(toOrigin($1)) }
    }
}
