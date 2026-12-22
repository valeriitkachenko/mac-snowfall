import CoreGraphics

/// Flakes at one distance from the viewer: far ones are small, slow, faint and plentiful.
struct SnowDepth {
    let scale: CGFloat
    let speed: CGFloat
    let flakesPerSecond: CGFloat
    let opacity: CGFloat

    static let farToNear = [
        SnowDepth(scale: 0.16, speed: 35, flakesPerSecond: 14, opacity: 0.55),
        SnowDepth(scale: 0.28, speed: 60, flakesPerSecond: 8, opacity: 0.8),
        SnowDepth(scale: 0.48, speed: 95, flakesPerSecond: 3, opacity: 0.95),
    ]
}
