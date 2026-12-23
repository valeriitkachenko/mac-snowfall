import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    /// How fast medium snow builds up on the ground, in points.
    private static let groundDepthPerSecond: CGFloat = 0.04
    private static let windowShareOfDepth: CGFloat = 0.6

    private let settings = Settings()
    private let windowSnow = WindowSnow()
    private let windowLights = WindowLights()
    private let tracker = WindowTracker()
    private var overlays: [OverlayWindow] = []
    /// Outlives the overlays, so changing a setting does not clear the snow.
    private var groundPiles: [CGDirectDisplayID: Pile] = [:]

    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let popover = NSPopover()

    func applicationDidFinishLaunching(_ notification: Notification) {
        setUpMenuBarItem()
        settings.onChange = { [weak self] in self?.apply($0) }
        NotificationCenter.default.addObserver(
            self, selector: #selector(rebuildOverlays),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
        windowSnow.animal = settings.animal
        rebuildOverlays()
        startSettlingSnow()
        tracker.onChange = { [weak self] in self?.moveSnow($0) }
        tracker.start()
    }

    private func apply(_ change: Settings.Change) {
        switch change {
        case .snow:
            rebuildOverlays()
        case .lights:
            if settings.isSnowingOverWindows { updateLights(around: DesktopWindow.allOnScreen()) }
        case .sweeper:
            windowSnow.animal = settings.animal
            if !settings.sweepsWindows { windowSnow.endVisit() }
        }
    }

    // MARK: Snow

    @objc private func rebuildOverlays() {
        overlays.forEach { $0.orderOut(nil) }
        overlays = settings.isSnowing ? NSScreen.screens.map(makeOverlay) : []
        overlays.forEach { $0.orderFrontRegardless() }

        tracker.isOn = settings.isSnowingOverWindows
        if !settings.isSnowGatheringOnWindows { windowSnow.endVisit() }
        if settings.isSnowingOverWindows {
            let windows = DesktopWindow.allOnScreen()
            windowSnow.redraw(windows, on: overlays.map(\.host), showsDrifts: settings.snowsOnWindows)
            updateLights(around: windows)
        }
    }

    private func makeOverlay(for screen: NSScreen) -> OverlayWindow {
        OverlayWindow(screen: screen, settings: settings, ground: groundPile(for: screen).layer)
    }

    private func groundPile(for screen: NSScreen) -> Pile {
        let screenNumber = NSDeviceDescriptionKey("NSScreenNumber")
        let display = (screen.deviceDescription[screenNumber] as? NSNumber)?.uint32Value ?? 0
        if let pile = groundPiles[display], pile.width == screen.frame.width { return pile }
        let pile = Pile(width: screen.frame.width, on: .ground)
        groundPiles[display] = pile
        return pile
    }

    private func startSettlingSnow() {
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.settleOneSecondOfSnow() }
        timer.tolerance = 0.1
        RunLoop.main.add(timer, forMode: .common)
    }

    private func settleOneSecondOfSnow() {
        guard settings.isSnowing else { return }
        let depth = Self.groundDepthPerSecond * settings.amount.multiplier
        CATransaction.withoutAnimation {
            groundPiles.values.forEach { $0.grow(by: depth, wind: settings.wind) }
            guard settings.isSnowGatheringOnWindows else { return }
            windowSnow.grow(by: depth * Self.windowShareOfDepth, wind: settings.wind)
            if settings.sweepsWindows { windowSnow.sendSweeperIfDue() }
        }
    }

    private func moveSnow(_ motion: WindowMotion.Result) {
        guard settings.isSnowingOverWindows else { return }
        motion.losingSnow.forEach(windowSnow.dropSnow)
        windowSnow.update(motion.windows, on: overlays.map(\.host),
                          showsDrifts: settings.snowsOnWindows, isMoving: motion.isMoving)
        updateLights(around: motion.windows)
    }

    private func updateLights(around windows: [DesktopWindow]) {
        windowLights.update(settings.hasFairyLights ? windows : [], on: overlays.map(\.host),
                            look: settings.lightsLook)
    }

    private func clearSnow() {
        groundPiles.values.forEach { $0.clear() }
        windowSnow.clear()
    }

    // MARK: Menu bar panel

    private func setUpMenuBarItem() {
        statusItem.button?.image = NSImage(systemSymbolName: "snowflake", accessibilityDescription: "Snowfall")
        statusItem.button?.target = self
        statusItem.button?.action = #selector(togglePanel)
        popover.behavior = .transient
        popover.delegate = self
    }

    @objc private func togglePanel() {
        guard !popover.isShown else { return popover.close() }
        guard let button = statusItem.button else { return }
        let content = makePanelController()
        popover.contentViewController = content
        popover.contentSize = content.sizeThatFits(in: CGSize(width: 1000, height: 2000))
        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        content.view.window?.makeKey()
    }

    private func makePanelController() -> NSHostingController<Panel> {
        let panel = Panel(settings: settings,
                          sendSweeper: { [weak self] in self?.windowSnow.sendSweeperNow() },
                          clearSnow: { [weak self] in self?.clearSnow() },
                          quit: { NSApp.terminate(nil) })
        let controller = NSHostingController(rootView: panel)
        // Otherwise the popover's arrow is counted twice and the panel gets cut off.
        controller.safeAreaRegions = []
        controller.sizingOptions = .preferredContentSize
        return controller
    }

    /// Lets go of the panel, so its live preview stops drawing.
    func popoverDidClose(_ notification: Notification) {
        popover.contentViewController = nil
    }
}
