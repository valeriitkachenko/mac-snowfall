import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private var statusItem: NSStatusItem!
    private var windows: [NSWindow] = []
    private let settings = Settings()
    private let popover = NSPopover()
    // Kept by display, so changing a setting does not sweep the snow away.
    private var piles: [CGDirectDisplayID: Pile] = [:]
    private let windowSnow = WindowSnow()
    private var hosts: [SnowHost] = []
    private let tracker = WindowTracker()

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.image = NSImage(systemSymbolName: "snowflake",
                                           accessibilityDescription: "Snowfall")
        statusItem.button?.target = self
        statusItem.button?.action = #selector(togglePanel)
        popover.behavior = .transient
        popover.delegate = self
        settings.onChange = { [weak self] change in
            guard let self else { return }
            switch change {
            case .snow: rebuild()
            case .sweeper:
                windowSnow.animal = settings.animal
                if !settings.sweeper { windowSnow.dismissSweeper() }
            }
        }
        NotificationCenter.default.addObserver(
            self, selector: #selector(rebuild),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
        windowSnow.animal = settings.animal
        rebuild()

        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            self?.settle(seconds: 1)
        }
        timer.tolerance = 0.1
        RunLoop.main.add(timer, forMode: .common)
        tracker.onChange = { [weak self] in self?.follow($0, live: $1) }
        tracker.start()
    }

    private func follow(_ motion: WindowMotion.Result, live: Bool) {
        guard settings.snowing && !settings.desktopOnly else { return }
        motion.falling.forEach(windowSnow.drop)
        windowSnow.update(motion.windows, hosts: hosts, ledges: settings.onWindows, live: live)
    }

    private func settle(seconds: CGFloat) {
        guard settings.snowing else { return }
        // Medium snow adds about 0.04 points a second, so a thin layer takes minutes.
        let depth = 0.04 * CGFloat(settings.amount.factor) * seconds
        let drift: CGFloat = settings.wind.tilt == 0 ? 0 : (settings.wind.tilt > 0 ? 1 : -1)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        piles.values.forEach { $0.grow(by: depth, wind: drift) }
        if settings.onWindows && !settings.desktopOnly {
            windowSnow.grow(by: depth * 0.6, wind: drift)
            if settings.sweeper { windowSnow.sendSweeperIfNeeded() }
        }
        CATransaction.commit()
    }

    private func pile(for screen: NSScreen) -> Pile {
        let key = NSDeviceDescriptionKey("NSScreenNumber")
        let id = (screen.deviceDescription[key] as? NSNumber)?.uint32Value ?? 0
        if let pile = piles[id], pile.width == screen.frame.width { return pile }
        let pile = Pile(width: screen.frame.width)
        piles[id] = pile
        return pile
    }

    @objc private func rebuild() {
        windows.forEach { $0.orderOut(nil) }
        hosts = []
        if !settings.snowing || !settings.onWindows || settings.desktopOnly { windowSnow.dismissSweeper() }
        tracker.isOn = settings.snowing && !settings.desktopOnly
        windows = settings.snowing ? NSScreen.screens.map(makeWindow) : []
        if settings.snowing && !settings.desktopOnly {
            windowSnow.update(openWindows(), hosts: hosts, ledges: settings.onWindows, force: true)
        }
    }

    private func makeWindow(for screen: NSScreen) -> NSWindow {
        let window = NSWindow(contentRect: screen.frame, styleMask: .borderless,
                              backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.ignoresMouseEvents = true
        window.collectionBehavior = [.canJoinAllSpaces, .stationary,
                                     .fullScreenAuxiliary, .ignoresCycle]
        window.level = settings.desktopOnly
            ? NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
            // Above windows, but behind the Dock and the menu bar.
            : NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.dockWindow)) - 1)

        let view = NSView(frame: CGRect(origin: .zero, size: screen.frame.size))
        view.wantsLayer = true
        view.layer?.addSublayer(makeSnow(size: screen.frame.size, amount: settings.amount, wind: settings.wind,
                                        flakeSize: settings.flakeSize, style: settings.style))
        let ground = pile(for: screen).layer
        ground.mask = nil
        view.layer?.addSublayer(ground)
        let ledges = CALayer()
        ledges.frame = CGRect(origin: .zero, size: screen.frame.size)
        view.layer?.addSublayer(ledges)
        hosts.append(SnowHost(layer: ledges, frame: screen.frame, ceiling: screen.visibleFrame.maxY,
                              ground: ground))
        window.contentView = view
        window.setFrame(screen.frame, display: true)
        window.orderFrontRegardless()
        return window
    }

    // MARK: Panel

    @objc private func togglePanel() {
        if popover.isShown { return popover.close() }
        guard let button = statusItem.button else { return }
        let panel = Panel(settings: settings,
                          sendSweeper: { [weak self] in self?.windowSnow.sendSweeperNow() },
                          clearSnow: { [weak self] in self?.clearSnow() },
                          quit: { NSApp.terminate(nil) })
        let host = NSHostingController(rootView: panel)
        // Without this the arrow's space is counted twice and the panel gets cut off.
        host.safeAreaRegions = []
        host.sizingOptions = .preferredContentSize
        popover.contentViewController = host
        popover.contentSize = host.sizeThatFits(in: CGSize(width: 1000, height: 2000))
        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
    }

    /// Drops the panel once closed, so its preview stops drawing.
    func popoverDidClose(_ notification: Notification) { popover.contentViewController = nil }

    private func clearSnow() {
        piles.values.forEach { $0.clear() }
        windowSnow.clear()
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
