import QuartzCore

/// Where snow is drawn on one display. Frames are in screen coordinates.
struct SnowHost {
    let layer: CALayer
    let frame: CGRect
    let menuBarBottom: CGFloat
    let ground: CALayer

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

extension CGPath {
    static func visiblePart(of area: CGRect, behind windows: [CGRect], relativeTo origin: CGPoint) -> CGPath {
        let toOrigin = { (rect: CGRect) in
            CGPath(rect: rect.offsetBy(dx: -origin.x, dy: -origin.y), transform: nil)
        }
        return windows.filter { $0.intersects(area) }
            .reduce(toOrigin(area)) { $0.subtracting(toOrigin($1)) }
    }
}
