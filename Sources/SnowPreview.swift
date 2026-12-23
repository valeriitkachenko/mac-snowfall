import SwiftUI

/// A small live preview of the current settings, with the main switch on top.
struct SnowPreview: View {
    @ObservedObject var settings: Settings
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isAnimating: Bool { settings.isSnowing && !reduceMotion }

    var body: some View {
        ZStack(alignment: .topLeading) {
            LinearGradient.sky
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !isAnimating)) { timeline in
                Canvas { context, size in
                    let time = timeline.date.timeIntervalSinceReferenceDate
                    if settings.isSnowing { drawSnow(in: context, size: size, time: time) }
                    drawShadeBehindTitle(in: context, size: size)
                    drawSnowyHill(in: context, size: size)
                    if settings.hasFairyLights { drawLights(in: context, size: size, time: isAnimating ? time : 0) }
                    if settings.sweepsWindows { drawAnimal(in: context, size: size, time: time) }
                }
            }
            .accessibilityHidden(true)
            header
        }
        .clipped()
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 1) {
                Text("Snowfall").font(.title3.weight(.bold))
                Text(settings.isSnowing ? "It's snowing" : "Snow is off").font(.caption).opacity(0.85)
            }
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.35), radius: 3)
            Spacer()
            Toggle("Snow", isOn: $settings.isSnowing).toggleStyle(.switch).labelsHidden()
        }
        .padding(16)
    }

    private func drawSnow(in context: GraphicsContext, size: CGSize, time: TimeInterval) {
        let images = settings.style.images
        for index in 0 ..< settings.amount.previewFlakeCount {
            let flake = PreviewFlake(index: index)
            let depth = flake.depth
            let side = FlakeArt.size * depth.scale * settings.flakeSize.multiplier * settings.style.multiplier
            let center = flake.position(at: time, in: size, tilt: settings.wind.tilt)
            var faded = context
            faded.opacity = depth.opacity
            faded.draw(Image(decorative: images[index % images.count], scale: 1),
                       in: CGRect(x: center.x - side / 2, y: center.y - side / 2, width: side, height: side))
        }
    }

    private func drawShadeBehindTitle(in context: GraphicsContext, size: CGSize) {
        let shade = Color(red: 0.08, green: 0.13, blue: 0.30)
        let gradient = Gradient(colors: [shade.opacity(0.9), shade.opacity(0)])
        context.fill(Path(CGRect(origin: .zero, size: size)),
                     with: .radialGradient(gradient, center: CGPoint(x: 40, y: 30), startRadius: 30, endRadius: 150))
    }

    private func drawSnowyHill(in context: GraphicsContext, size: CGSize) {
        var hill = Path()
        hill.move(to: CGPoint(x: 0, y: size.height))
        for x in stride(from: 0, through: size.width, by: 4) {
            hill.addLine(to: CGPoint(x: x, y: size.height - 13 - 4 * sin(x / 47) - 2 * sin(x / 19 + 1)))
        }
        hill.addLine(to: CGPoint(x: size.width, y: size.height))
        let gradient = Gradient(colors: [.white, Color(red: 0.80, green: 0.88, blue: 0.98)])
        context.fill(hill, with: .linearGradient(gradient, startPoint: CGPoint(x: 0, y: size.height - 18),
                                                 endPoint: CGPoint(x: 0, y: size.height)))
    }

    /// The lights hang from the top edge, whichever sides they are on for windows.
    private func drawLights(in context: GraphicsContext, size: CGSize, time: TimeInterval) {
        let art = FairyLightArt.of(settings.lightStyle)
        let scaleBelowTitle: CGFloat = 0.75
        let scale = settings.lightSize.scale * scaleBelowTitle
        let count = Int(size.width / settings.lightSize.spacing)
        let spacing = size.width / CGFloat(count)

        var wire = Path()
        wire.move(to: .zero)
        for index in 0 ..< count {
            let start = CGFloat(index) * spacing
            wire.addQuadCurve(to: CGPoint(x: start + spacing, y: 0), control: CGPoint(x: start + spacing / 2, y: 5))
        }
        context.stroke(wire, with: .color(Color(cgColor: art.wireColor)), lineWidth: 1.1)

        for index in 0 ..< count {
            let kind = index % FairyLightArt.kindCount
            let light = art.lights[kind]
            var hanging = context
            hanging.translateBy(x: (CGFloat(index) + 0.5) * spacing, y: 2.5)
            hanging.scaleBy(x: scale, y: scale)
            hanging.rotate(by: .degrees(180))
            hanging.draw(Image(decorative: light.bulb, scale: 1),
                         in: CGRect(x: -art.bulbSize.width / 2, y: -art.bulbSize.height,
                                    width: art.bulbSize.width, height: art.bulbSize.height))
            let phase = time / settings.twinkle.period + Double(kind) / Double(FairyLightArt.kindCount)
            hanging.opacity = settings.twinkle.brightness(at: phase)
            hanging.draw(Image(decorative: light.glow, scale: 1),
                         in: CGRect(origin: CGPoint(x: -FairyLightArt.glowDiameter / 2,
                                                    y: -art.glowDistance - FairyLightArt.glowDiameter / 2),
                                    size: FairyLightArt.glowSize))
        }
    }

    private func drawAnimal(in context: GraphicsContext, size: CGSize, time: TimeInterval) {
        let picture = AnimalArt.frame(settings.animal, at: isAnimating ? time : 0)
        context.draw(Image(decorative: picture, scale: AnimalArt.pixelsPerPoint),
                     in: CGRect(x: size.width - 142, y: size.height - 73, width: 66, height: 66))
    }
}

/// Everything about a flake follows from its index, so it keeps its path from frame to frame.
private struct PreviewFlake {
    let index: Int

    private var depthIndex: Int {
        if index.isMultiple(of: 6) { return 2 }
        return index.isMultiple(of: 3) ? 1 : 0
    }

    var depth: SnowDepth { SnowDepth.farToNear[depthIndex] }
    private var speed: Double { [16, 26, 40][depthIndex] }

    func position(at time: TimeInterval, in size: CGSize, tilt: CGFloat) -> CGPoint {
        let height = size.height + 80
        let width = size.width + 40
        let fallen = (time * speed + scatter(1) * height).truncatingRemainder(dividingBy: height)
        let x = (scatter(2) * width + tan(tilt) * fallen).truncatingRemainder(dividingBy: width)
        return CGPoint(x: (x < 0 ? x + width : x) - 20, y: fallen - 40)
    }

    /// A repeatable random number from 0 to 1.
    private func scatter(_ salt: Double) -> Double {
        let noise = sin(Double(index) * 12.9898 + salt * 78.233) * 43758.5453
        return noise - noise.rounded(.down)
    }
}

private extension Amount {
    var previewFlakeCount: Int {
        switch self {
        case .light: 12
        case .medium: 26
        case .blizzard: 64
        }
    }
}
