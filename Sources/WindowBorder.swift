import CoreGraphics

/// The rounded outline of a window, walked counterclockwise from its bottom left corner.
struct WindowBorder {
    struct Spot {
        let position: CGPoint
        /// Points away from the window and has a length of 1.
        let outward: CGVector

        /// 1 along the sides, falling to 0 in the middle of a corner.
        var straightness: CGFloat { abs(outward.dx * outward.dx - outward.dy * outward.dy) }

        /// Corners are split evenly between the sides that meet there.
        var side: WindowSides {
            abs(outward.dx) > abs(outward.dy)
                ? (outward.dx < 0 ? .left : .right)
                : (outward.dy < 0 ? .bottom : .top)
        }
    }

    private static let cornerRadius: CGFloat = 16

    let size: CGSize

    private var cornerLength: CGFloat { .pi / 2 * Self.cornerRadius }

    var length: CGFloat {
        2 * (size.width + size.height) - 8 * Self.cornerRadius + 4 * cornerLength
    }

    func spot(at distance: CGFloat) -> Spot {
        let radius = Self.cornerRadius
        let width = size.width - 2 * radius
        let height = size.height - 2 * radius
        let sides: [(cornerCenter: CGPoint, length: CGFloat, outward: CGVector)] = [
            (CGPoint(x: radius, y: radius), width, CGVector(dx: 0, dy: -1)),
            (CGPoint(x: radius + width, y: radius), height, CGVector(dx: 1, dy: 0)),
            (CGPoint(x: radius + width, y: radius + height), width, CGVector(dx: 0, dy: 1)),
            (CGPoint(x: radius, y: radius + height), height, CGVector(dx: -1, dy: 0)),
        ]

        var remaining = distance.truncatingRemainder(dividingBy: length)
        for side in sides {
            let alongSide = min(remaining, side.length)
            let intoCorner = min(remaining - alongSide, cornerLength)
            if remaining <= side.length + cornerLength {
                let outward = side.outward.rotated(by: intoCorner / radius)
                let forward = side.outward.rotated(by: .pi / 2)
                return Spot(position: CGPoint(x: side.cornerCenter.x + forward.dx * alongSide + outward.dx * radius,
                                              y: side.cornerCenter.y + forward.dy * alongSide + outward.dy * radius),
                            outward: outward)
            }
            remaining -= side.length + cornerLength
        }
        return spot(at: 0)
    }
}

private extension CGVector {
    func rotated(by angle: CGFloat) -> CGVector {
        CGVector(dx: dx * cos(angle) - dy * sin(angle), dy: dx * sin(angle) + dy * cos(angle))
    }
}
