import SwiftUI

/// The panel that opens from the snowflake in the menu bar.
struct Panel: View {
    @ObservedObject var settings: Settings
    var sendSweeper: () -> Void
    var clearSnow: () -> Void
    var quit: () -> Void

    @StateObject private var tabs = Tabs()

    var body: some View {
        VStack(spacing: 0) {
            SnowPreview(settings: settings)
                .frame(height: 104)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .padding([.horizontal, .top], 10)
            VStack(spacing: 14) {
                Picker("Page", selection: $tabs.page) {
                    Text("Snow").tag(Tabs.Page.snow)
                    Text("Helper").tag(Tabs.Page.helper)
                }
                .buttonSizing(.flexible)

                // Both pages take up room, so the panel keeps its size when switching.
                ZStack(alignment: .top) {
                    page(.snow) { snowPage }
                    page(.helper) { helperPage }
                }

                Divider()
                HStack(spacing: 8) {
                    Button(action: clearSnow) {
                        Text("Clear Snow").frame(maxWidth: .infinity)
                    }
                    Button(action: quit) {
                        Text("Quit").frame(maxWidth: .infinity)
                    }
                    .keyboardShortcut("q")
                }
                .controlSize(.large)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(16)
        }
        .frame(width: 320)
        .fixedSize()
    }

    private func page<Content: View>(_ page: Tabs.Page, @ViewBuilder _ content: () -> Content) -> some View {
        let open = tabs.page == page
        return content().opacity(open ? 1 : 0).disabled(!open).allowsHitTesting(open).accessibilityHidden(!open)
    }

    private var snowPage: some View {
        VStack(alignment: .leading, spacing: 12) {
            Group {
                section("Style") {
                    HStack(spacing: 8) {
                        ForEach(FlakeStyle.allCases, id: \.self) { style in
                            Tile(name: style.title, picture: style.images[0], points: 28, height: 42,
                                 selected: settings.style == style) { settings.style = style }
                        }
                    }
                }
                section("Flake size", value: settings.flakeSize.title) {
                    HStack(spacing: 8) {
                        ForEach(FlakeSize.allCases, id: \.self) { size in
                            Tile(name: size.title, showsName: false, picture: settings.style.images[0],
                                 points: 9 + 5 * CGFloat(size.rawValue), height: 36,
                                 selected: settings.flakeSize == size) { settings.flakeSize = size }
                        }
                    }
                }
                section("Amount") {
                    Picker("Amount", selection: $settings.amount) {
                        ForEach(Amount.allCases, id: \.self) { Text($0.title).tag($0) }
                    }
                    .buttonSizing(.flexible)
                }
                section("Wind") {
                    Picker("Wind", selection: $settings.wind) {
                        ForEach(Wind.allCases, id: \.self) { Text($0.label).tag($0) }
                    }
                    .buttonSizing(.flexible)
                }
            }
            .disabled(!settings.snowing)
            .opacity(settings.snowing ? 1 : 0.5)
            row("Snowy windows", "macwindow", $settings.onWindows)
                .disabled(settings.desktopOnly)
                .padding(.top, 2)
            row("Keep snow behind windows", "square.3.layers.3d.bottom.filled", $settings.desktopOnly)
        }
    }

    private var helperPage: some View {
        VStack(spacing: 12) {
            row("Sweep snow off windows", "pawprint.fill", $settings.sweeper)
            VStack(spacing: 10) {
                ForEach([[Animal.raccoon, .cat], [.bear, .deer]], id: \.self) { pair in
                    HStack(spacing: 10) {
                        ForEach(pair, id: \.self) { animal in
                            Tile(name: animal.title, picture: AnimalArt.frame(animal, at: 0.3), points: 84,
                                 height: 90, selected: settings.animal == animal) { settings.animal = animal }
                        }
                    }
                }
            }
            .disabled(!settings.sweeper)
            .opacity(settings.sweeper ? 1 : 0.5)
            Button(action: sendSweeper) {
                Text("Send the \(settings.animal.title) Now").frame(maxWidth: .infinity)
            }
            .controlSize(.large)
            .disabled(!settings.ledges)
            Text("Needs snow, with Snowy windows on.")
                .font(.caption).foregroundStyle(.secondary)
                .opacity(settings.ledges ? 0 : 1)
        }
    }

    private func section<Content: View>(_ title: String, value: String? = nil,
                                        @ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).font(.subheadline.weight(.semibold))
                Spacer()
                if let value { Text(value).font(.subheadline).foregroundStyle(.secondary) }
            }
            content()
        }
    }

    private func row(_ title: String, _ symbol: String, _ value: Binding<Bool>) -> some View {
        HStack(spacing: 10) {
            Image(systemName: symbol).foregroundStyle(.secondary).frame(width: 18)
            Text(title)
            Spacer()
            Toggle(title, isOn: value).toggleStyle(.switch).controlSize(.mini)
        }
    }
}

private extension Wind {
    var label: String { ["← Left", "Calm", "Right →"][rawValue] }
}

private let sky = LinearGradient(colors: [Color(red: 0.10, green: 0.16, blue: 0.34),
                                          Color(red: 0.36, green: 0.49, blue: 0.72)],
                                 startPoint: .top, endPoint: .bottom)

// These two hold view state in objects, which builds without Xcode installed.
private final class Pointer: ObservableObject { @Published var isOver = false }
private final class Tabs: ObservableObject {
    enum Page { case snow, helper }
    @Published var page = Page.snow
}

/// A picture button on a patch of sky.
private struct Tile: View {
    let name: String
    var showsName = true
    let picture: CGImage
    let points: CGFloat
    let height: CGFloat
    let selected: Bool
    let choose: () -> Void
    @StateObject private var pointer = Pointer()

    var body: some View {
        Button(action: choose) {
            VStack(spacing: 4) {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(sky)
                    .brightness(pointer.isOver && !selected ? 0.07 : 0)
                    .overlay {
                        Image(decorative: picture, scale: 1).resizable().frame(width: points, height: points)
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(Color.accentColor, lineWidth: 2.5)
                            .padding(-3.5)
                            .opacity(selected ? 1 : 0)
                    }
                    .frame(height: height)
                if showsName {
                    Text(name).font(.caption)
                        .foregroundStyle(selected ? .primary : .secondary)
                        .padding(.top, 2)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { pointer.isOver = $0 }
        .help(name)
        .accessibilityLabel(name)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// A small live preview of the current settings, with the main switch.
private struct SnowPreview: View {
    @ObservedObject var settings: Settings
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .topLeading) {
            sky
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion || !settings.snowing)) { line in
                Canvas { ctx, size in
                    paint(ctx, size, line.date.timeIntervalSinceReferenceDate)
                }
            }
            .accessibilityHidden(true)
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Snowfall").font(.title3.weight(.bold))
                    Text(settings.snowing ? "It's snowing" : "Snow is off").font(.caption).opacity(0.85)
                }
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.35), radius: 3)
                Spacer()
                Toggle("Snow", isOn: $settings.snowing)
                    .toggleStyle(.switch).labelsHidden()
            }
            .padding(16)
        }
        .clipped()
    }

    private func paint(_ ctx: GraphicsContext, _ size: CGSize, _ time: TimeInterval) {
        if settings.snowing {
            let images = settings.style.images
            let count = [12, 26, 64][settings.amount.rawValue]
            for i in 0 ..< count {
                // Repeatable scatter, so flakes keep their paths between frames.
                func chance(_ k: Double) -> Double {
                    let v = sin(Double(i) * 12.9898 + k * 78.233) * 43758.5453
                    return v - v.rounded(.down)
                }
                let depth = i % 6 == 0 ? 2 : (i % 3 == 0 ? 1 : 0)
                let speed = [16.0, 26, 40][depth]
                let points = 32 * [0.16, 0.28, 0.48][depth] * settings.flakeSize.factor * settings.style.factor
                let tall = size.height + 80, wide = size.width + 40
                let fallen = (time * speed + chance(1) * tall).truncatingRemainder(dividingBy: tall)
                var x = (chance(2) * wide + tan(settings.wind.tilt) * fallen).truncatingRemainder(dividingBy: wide)
                if x < 0 { x += wide }
                var flake = ctx
                flake.opacity = [0.55, 0.8, 0.95][depth]
                flake.draw(Image(decorative: images[i % images.count], scale: 1),
                           in: CGRect(x: x - 20 - points / 2, y: fallen - 40 - points / 2,
                                      width: points, height: points))
            }
        }
        // Keeps the title readable behind large flakes
        let shade = Color(red: 0.08, green: 0.13, blue: 0.30)
        ctx.fill(Path(CGRect(origin: .zero, size: size)),
                 with: .radialGradient(Gradient(colors: [shade.opacity(0.9), shade.opacity(0)]),
                                       center: CGPoint(x: 40, y: 30), startRadius: 30, endRadius: 150))
        // A snowy hill along the bottom
        var hill = Path()
        hill.move(to: CGPoint(x: 0, y: size.height))
        for x in stride(from: 0, through: size.width, by: 4) {
            hill.addLine(to: CGPoint(x: x, y: size.height - 13 - 4 * sin(x / 47) - 2 * sin(x / 19 + 1)))
        }
        hill.addLine(to: CGPoint(x: size.width, y: size.height))
        ctx.fill(hill, with: .linearGradient(Gradient(colors: [.white, Color(red: 0.80, green: 0.88, blue: 0.98)]),
                                             startPoint: CGPoint(x: 0, y: size.height - 18),
                                             endPoint: CGPoint(x: 0, y: size.height)))
        if settings.sweeper {
            let picture = AnimalArt.frame(settings.animal, at: settings.snowing && !reduceMotion ? time : 0)
            ctx.draw(Image(decorative: picture, scale: AnimalArt.pixels),
                     in: CGRect(x: size.width - 142, y: size.height - 73, width: 66, height: 66))
        }
    }
}
