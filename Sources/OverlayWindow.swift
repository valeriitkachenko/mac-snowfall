import AppKit

/// A transparent window that covers one screen with snow and lets every click through.
final class OverlayWindow: NSWindow {
    let host: SnowHost

    init(screen: NSScreen, settings: Settings, ground: CALayer) {
        let bounds = CGRect(origin: .zero, size: screen.frame.size)
        let windowSnow = CALayer()
        windowSnow.frame = bounds
        host = SnowHost(layer: windowSnow, frame: screen.frame,
                        menuBarBottom: screen.visibleFrame.maxY, ground: ground)
        super.init(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)

        isReleasedWhenClosed = false
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        ignoresMouseEvents = true
        collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        level = settings.staysBehindWindows ? .aboveDesktopIcons : .belowDock

        let view = NSView(frame: bounds)
        view.wantsLayer = true
        view.layer?.addSublayer(CAEmitterLayer.snowfall(
            size: bounds.size, amount: settings.amount, wind: settings.wind,
            flakeSize: settings.flakeSize, style: settings.style))
        ground.mask = nil
        view.layer?.addSublayer(ground)
        view.layer?.addSublayer(windowSnow)
        contentView = view
        setFrame(screen.frame, display: true)
    }
}

private extension NSWindow.Level {
    static let aboveDesktopIcons = Self(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
    static let belowDock = Self(rawValue: Int(CGWindowLevelForKey(.dockWindow)) - 1)
}
