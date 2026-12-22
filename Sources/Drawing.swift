import QuartzCore

extension CGColorSpace {
    static let standardRGB = CGColorSpace(name: CGColorSpace.sRGB)!
}

extension CGColor {
    static let solidWhite = CGColor(red: 1, green: 1, blue: 1, alpha: 1)

    static func hex(_ hex: Int, alpha: CGFloat = 1) -> CGColor {
        CGColor(srgbRed: CGFloat(hex >> 16 & 255) / 255,
                green: CGFloat(hex >> 8 & 255) / 255,
                blue: CGFloat(hex & 255) / 255,
                alpha: alpha)
    }

    var transparent: CGColor { copy(alpha: 0)! }
}

extension CGGradient {
    static func through(_ colors: [CGColor], at locations: [CGFloat]) -> CGGradient {
        CGGradient(colorsSpace: .standardRGB, colors: colors as CFArray, locations: locations)!
    }
}

extension CGContext {
    /// Uses the GPU's own pixel layout, so Core Animation can show the images without converting them.
    static func bitmap(width: Int, height: Int) -> CGContext {
        CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                  space: .standardRGB,
                  bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue
                      | CGBitmapInfo.byteOrder32Little.rawValue)!
    }

    func fillCircle(center: CGPoint, radius: CGFloat, with gradient: CGGradient) {
        drawRadialGradient(gradient, startCenter: center, startRadius: 0,
                           endCenter: center, endRadius: radius, options: [])
    }
}

extension CATransaction {
    static func withoutAnimation(_ changes: () -> Void) {
        begin()
        setDisableActions(true)
        changes()
        commit()
    }
}
