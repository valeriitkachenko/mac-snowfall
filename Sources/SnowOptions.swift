import CoreGraphics

/// A choice in the panel. Raw values are saved, so existing cases must keep their order.
protocol SnowOption: RawRepresentable, CaseIterable, Hashable where RawValue == Int {
    var title: String { get }
}

extension SnowOption {
    var title: String { "\(self)".capitalized }
}

enum Amount: Int, SnowOption {
    case light, medium, blizzard

    var multiplier: CGFloat {
        switch self {
        case .light: 0.4
        case .medium: 1
        case .blizzard: 3
        }
    }
}

enum Wind: Int, SnowOption {
    case left, calm, right

    var title: String {
        switch self {
        case .left: "← Left"
        case .calm: "Calm"
        case .right: "Right →"
        }
    }

    /// Radians away from straight down.
    var tilt: CGFloat {
        switch self {
        case .left: -0.35
        case .calm: 0
        case .right: 0.35
        }
    }
}

enum FlakeSize: Int, SnowOption {
    case tiny, small, medium, large, huge

    var multiplier: CGFloat {
        switch self {
        case .tiny: 0.45
        case .small: 0.7
        case .medium: 1
        case .large: 1.5
        case .huge: 2.2
        }
    }
}

enum FlakeStyle: Int, SnowOption {
    case soft, crystals, fluffy, pixel

    /// Detailed shapes need more room than a plain dot to be recognisable.
    var multiplier: CGFloat {
        switch self {
        case .soft, .pixel: 1.1
        case .crystals: 1.9
        case .fluffy: 1.5
        }
    }

    var spinRange: CGFloat {
        switch self {
        case .soft, .pixel: 0
        case .crystals: 0.9
        case .fluffy: 0.5
        }
    }

    var images: [CGImage] {
        switch self {
        case .soft: FlakeArt.soft
        case .crystals: FlakeArt.crystals
        case .fluffy: FlakeArt.fluffy
        case .pixel: FlakeArt.pixel
        }
    }
}

enum Animal: Int, SnowOption {
    case raccoon, cat, bear, deer
}
