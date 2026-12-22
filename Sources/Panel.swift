import SwiftUI

/// The settings panel that opens from the snowflake in the menu bar.
struct Panel: View {
    @ObservedObject var settings: Settings
    let sendSweeper: () -> Void
    let clearSnow: () -> Void
    let quit: () -> Void

    @StateObject private var tabs = TabSelection()

    var body: some View {
        VStack(spacing: 0) {
            SnowPreview(settings: settings)
                .frame(height: 104)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .padding([.horizontal, .top], 10)
            VStack(spacing: 14) {
                Picker("Page", selection: $tabs.selected) {
                    Text("Snow").tag(TabSelection.Tab.snow)
                    Text("Helper").tag(TabSelection.Tab.helper)
                }
                .buttonSizing(.flexible)
                pages
                Divider()
                footer
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(16)
        }
        .frame(width: 320)
        .fixedSize()
    }

    /// Both pages are always laid out, so the panel keeps its size when switching.
    private var pages: some View {
        ZStack(alignment: .top) {
            SnowPage(settings: settings).shownOnly(when: tabs.selected == .snow)
            HelperPage(settings: settings, sendSweeper: sendSweeper).shownOnly(when: tabs.selected == .helper)
        }
    }

    private var footer: some View {
        HStack(spacing: 8) {
            WideButton(title: "Clear Snow", action: clearSnow)
            WideButton(title: "Quit", action: quit).keyboardShortcut("q")
        }
    }
}

/// An object because `@State` only compiles with Xcode installed.
private final class TabSelection: ObservableObject {
    enum Tab { case snow, helper }
    @Published var selected = Tab.snow
}

private struct SnowPage: View {
    @ObservedObject var settings: Settings

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Group {
                PanelSection("Style") { stylePicker }
                PanelSection("Flake size", value: settings.flakeSize.title) { sizePicker }
                PanelSection("Amount") { SegmentedOptions("Amount", selection: $settings.amount) }
                PanelSection("Wind") { SegmentedOptions("Wind", selection: $settings.wind) }
            }
            .dimmed(unless: settings.isSnowing)
            SwitchRow("Snowy windows", symbol: "macwindow", isOn: $settings.snowsOnWindows)
                .disabled(settings.staysBehindWindows)
                .padding(.top, 2)
            SwitchRow("Keep snow behind windows", symbol: "square.3.layers.3d.bottom.filled",
                      isOn: $settings.staysBehindWindows)
        }
    }

    private var stylePicker: some View {
        HStack(spacing: 8) {
            ForEach(FlakeStyle.allCases, id: \.self) { style in
                PictureTile(name: style.title, picture: style.images[0], pictureSize: 28, height: 42,
                            isSelected: settings.style == style) { settings.style = style }
            }
        }
    }

    private var sizePicker: some View {
        HStack(spacing: 8) {
            ForEach(FlakeSize.allCases, id: \.self) { size in
                PictureTile(name: size.title, showsName: false, picture: settings.style.images[0],
                            pictureSize: 9 + 5 * CGFloat(size.rawValue), height: 36,
                            isSelected: settings.flakeSize == size) { settings.flakeSize = size }
            }
        }
    }
}

private struct HelperPage: View {
    @ObservedObject var settings: Settings
    let sendSweeper: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            SwitchRow("Sweep snow off windows", symbol: "pawprint.fill", isOn: $settings.sweepsWindows)
            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    tile(for: .raccoon)
                    tile(for: .cat)
                }
                HStack(spacing: 10) {
                    tile(for: .bear)
                    tile(for: .deer)
                }
            }
            .dimmed(unless: settings.sweepsWindows)
            WideButton(title: "Send the \(settings.animal.title) Now", action: sendSweeper)
                .disabled(!settings.isSnowGatheringOnWindows)
            Text("Needs snow, with Snowy windows on.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .opacity(settings.isSnowGatheringOnWindows ? 0 : 1)
        }
    }

    private func tile(for animal: Animal) -> some View {
        PictureTile(name: animal.title, picture: AnimalArt.frame(animal, at: 0.3), pictureSize: 84, height: 90,
                    isSelected: settings.animal == animal) { settings.animal = animal }
    }
}
