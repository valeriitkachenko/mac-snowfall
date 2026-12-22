import SwiftUI

struct PanelSection<Content: View>: View {
    private let title: String
    private let value: String?
    private let content: Content

    init(_ title: String, value: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.value = value
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).font(.subheadline.weight(.semibold))
                Spacer()
                if let value {
                    Text(value).font(.subheadline).foregroundStyle(.secondary)
                }
            }
            content
        }
    }
}

struct SegmentedOptions<Option: SnowOption>: View where Option.AllCases: RandomAccessCollection {
    private let name: String
    @Binding private var selection: Option

    init(_ name: String, selection: Binding<Option>) {
        self.name = name
        _selection = selection
    }

    var body: some View {
        Picker(name, selection: $selection) {
            ForEach(Option.allCases, id: \.self) { Text($0.title).tag($0) }
        }
        .buttonSizing(.flexible)
    }
}

struct SwitchRow: View {
    private let title: String
    private let symbol: String
    @Binding private var isOn: Bool

    init(_ title: String, symbol: String, isOn: Binding<Bool>) {
        self.title = title
        self.symbol = symbol
        _isOn = isOn
    }

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: symbol).foregroundStyle(.secondary).frame(width: 18)
            Text(title)
            Spacer()
            Toggle(title, isOn: $isOn).toggleStyle(.switch).controlSize(.mini)
        }
    }
}

struct WideButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title).frame(maxWidth: .infinity)
        }
        .controlSize(.large)
    }
}

extension View {
    func dimmed(unless isEnabled: Bool) -> some View {
        disabled(!isEnabled).opacity(isEnabled ? 1 : 0.5)
    }

    /// Hides the view but keeps its space.
    func shownOnly(when isShown: Bool) -> some View {
        opacity(isShown ? 1 : 0)
            .disabled(!isShown)
            .allowsHitTesting(isShown)
            .accessibilityHidden(!isShown)
    }
}
