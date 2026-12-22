import SwiftUI

/// A button that shows a picture against the sky.
struct PictureTile: View {
    let name: String
    var showsName = true
    let picture: CGImage
    let pictureSize: CGFloat
    let height: CGFloat
    let isSelected: Bool
    let select: () -> Void

    @StateObject private var hover = Hover()

    var body: some View {
        Button(action: select) {
            VStack(spacing: 4) {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(LinearGradient.sky)
                    .brightness(hover.isActive && !isSelected ? 0.07 : 0)
                    .overlay {
                        Image(decorative: picture, scale: 1)
                            .resizable()
                            .frame(width: pictureSize, height: pictureSize)
                    }
                    .overlay { selectionRing }
                    .frame(height: height)
                if showsName {
                    Text(name)
                        .font(.caption)
                        .foregroundStyle(isSelected ? .primary : .secondary)
                        .padding(.top, 2)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hover.isActive = $0 }
        .help(name)
        .accessibilityLabel(name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var selectionRing: some View {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .strokeBorder(Color.accentColor, lineWidth: 2.5)
            .padding(-3.5)
            .opacity(isSelected ? 1 : 0)
    }
}

/// An object because `@State` only compiles with Xcode installed.
private final class Hover: ObservableObject {
    @Published var isActive = false
}

extension LinearGradient {
    static let sky = LinearGradient(colors: [Color(red: 0.10, green: 0.16, blue: 0.34),
                                             Color(red: 0.36, green: 0.49, blue: 0.72)],
                                    startPoint: .top, endPoint: .bottom)
}
