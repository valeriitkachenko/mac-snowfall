import CoreGraphics

/// How every string of fairy lights looks.
struct LightsLook: Equatable {
    let style: LightStyle
    let size: LightSize
    let twinkle: Twinkle
    let sides: WindowSides
}

enum LightStyle: Int, SnowOption {
    case classic, warm, icy, stars
}

enum LightSize: Int, SnowOption {
    case small, medium, large

    var scale: CGFloat {
        switch self {
        case .small: 0.75
        case .medium: 1
        case .large: 1.45
        }
    }

    var spacing: CGFloat {
        switch self {
        case .small: 22
        case .medium: 30
        case .large: 42
        }
    }
}

enum Twinkle: Int, SnowOption {
    case steady, gentle, flicker

    var period: Double { 4 }

    /// `phase` runs from 0 to 1 over one period. Flickering stays below three flashes a second,
    /// the usual limit for people sensitive to flashing.
    func brightness(at phase: Double) -> Double {
        let turn = 2 * Double.pi * phase
        switch self {
        case .steady:
            return 1
        case .gentle:
            return 0.6 + 0.4 * cos(turn)
        case .flicker:
            let uneven = 0.6 + 0.25 * sin(3 * turn) + 0.2 * sin(7 * turn + 1) + 0.12 * sin(11 * turn + 2)
            return min(1, max(0.1, uneven))
        }
    }
}

struct WindowSides: OptionSet {
    let rawValue: Int

    static let left = WindowSides(rawValue: 1)
    static let right = WindowSides(rawValue: 2)
    static let bottom = WindowSides(rawValue: 4)
    static let top = WindowSides(rawValue: 8)
    static let all: WindowSides = [.left, .right, .bottom, .top]
}
