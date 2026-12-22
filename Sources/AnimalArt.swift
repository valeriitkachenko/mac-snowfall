import CoreGraphics

/// Pictures of the sweeping animals. Each has one short loop, drawn frame by frame as it
/// is first needed and then replayed.
enum AnimalArt {
    /// The animals face right, with their feet around (0, 0).
    static let bounds = CGRect(x: -34, y: -4, width: 72, height: 72)
    static let pixelsPerPoint: CGFloat = 3
    static let broomReach: CGFloat = 27

    private struct FrameKey: Hashable {
        let animal: Animal
        let index: Int
        let isBlinking: Bool
    }

    private static let framesPerLoop = 34
    private static let loopDuration = 1.13
    private static let secondsBetweenBlinks = 3.1
    private static let blinkDuration = 0.13
    private static var drawnFrames: [FrameKey: CGImage] = [:]

    static func frame(_ animal: Animal, at time: Double) -> CGImage {
        let index = Int(time / loopDuration * Double(framesPerLoop)) % framesPerLoop
        let isBlinking = time.truncatingRemainder(dividingBy: secondsBetweenBlinks) < blinkDuration
        let key = FrameKey(animal: animal, index: index, isBlinking: isBlinking)
        if let drawn = drawnFrames[key] { return drawn }
        let image = draw(key)
        drawnFrames[key] = image
        return image
    }

    private static func draw(_ key: FrameKey) -> CGImage {
        let context = CGContext.bitmap(width: Int(bounds.width * pixelsPerPoint),
                                       height: Int(bounds.height * pixelsPerPoint))
        context.scaleBy(x: pixelsPerPoint, y: pixelsPerPoint)
        context.translateBy(x: -bounds.minX, y: -bounds.minY)
        let phase = CGFloat(key.index) / CGFloat(framesPerLoop) * 2 * .pi
        AnimalPainter(context: context, animal: key.animal, phase: phase, isBlinking: key.isBlinking).paint()
        return context.makeImage()!
    }
}
