import AppKit

/// Watches the windows of other apps: lightly while nothing moves, and on every screen
/// refresh while something does.
final class WindowTracker: NSObject {
    var onChange: ((WindowMotion.Result) -> Void)?
    var isOn = true

    private static let idleInterval = 1.0 / 30

    private var motion = WindowMotion()
    private var windows: [DesktopWindow] = []
    private var checksSinceStart = 0
    private var watchCloselyUntil = 0.0
    private var displayLink: CADisplayLink?
    private var clickMonitor: Any?

    private var isWatchingClosely: Bool { displayLink.map { !$0.isPaused } ?? false }

    func start() {
        let timer = Timer(timeInterval: Self.idleInterval, repeats: true) { [weak self] _ in
            self?.idleCheck()
        }
        RunLoop.main.add(timer, forMode: .common)

        // Clicks and app switches can raise, drag or minimise a window.
        clickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .leftMouseUp]) { [weak self] _ in
            self?.watchClosely()
        }
        for name in [NSWorkspace.didActivateApplicationNotification,
                     NSWorkspace.activeSpaceDidChangeNotification,
                     NSWorkspace.didHideApplicationNotification] {
            NSWorkspace.shared.notificationCenter.addObserver(
                self, selector: #selector(watchClosely), name: name, object: nil)
        }
    }

    private func idleCheck() {
        guard !isWatchingClosely else { return }
        check(relistingEvery: 6, frameDuration: Self.idleInterval, displayDelay: 0)
    }

    @objc private func watchClosely() {
        guard isOn else { return }
        watchCloselyUntil = CACurrentMediaTime() + 0.5
        windows = DesktopWindow.allOnScreen()
        check(relistingEvery: nil, frameDuration: Self.idleInterval, displayDelay: 0)
        resumeDisplayLink()
    }

    @objc private func screenWillRefresh(_ link: CADisplayLink) {
        let untilShown = link.targetTimestamp - CACurrentMediaTime()
        check(relistingEvery: 12, frameDuration: max(0.004, link.duration),
              displayDelay: min(0.02, max(0, untilShown)))
    }

    private func resumeDisplayLink() {
        if displayLink == nil {
            displayLink = NSScreen.main?.displayLink(target: self, selector: #selector(screenWillRefresh))
            displayLink?.add(to: .main, forMode: .common)
        }
        displayLink?.isPaused = false
    }

    private func check(relistingEvery interval: Int?, frameDuration: Double, displayDelay: Double) {
        guard isOn else {
            displayLink?.isPaused = true
            return
        }
        checksSinceStart += 1
        let isRelistingDue = interval.map { checksSinceStart.isMultiple(of: $0) } ?? false
        let refreshed = isRelistingDue ? nil : DesktopWindow.refresh(windows)
        windows = refreshed ?? DesktopWindow.allOnScreen()

        let moment = WindowMotion.Moment(time: CACurrentMediaTime(),
                                         pointer: NSEvent.mouseLocation,
                                         isMousePressed: NSEvent.pressedMouseButtons & 1 == 1,
                                         frameDuration: frameDuration,
                                         displayDelay: displayDelay)
        let result = motion.step(windows, at: moment)
        onChange?(result)

        if result.isMoving || moment.isMousePressed || moment.time < watchCloselyUntil {
            resumeDisplayLink()
        } else {
            displayLink?.isPaused = true
        }
    }
}
