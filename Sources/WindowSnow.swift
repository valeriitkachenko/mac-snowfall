import QuartzCore

/// Snow on the top edges of all windows, and the animal that visits to sweep it off.
final class WindowSnow {
    private struct Visit {
        let sweeper: Sweeper
        let window: CGWindowID
        let timer: Timer
        var secondsOutOfSight: CGFloat = 0
    }

    private static let secondsToKeepUnseenSnow = 120.0
    private static let secondsBeforeFirstVisit = 20.0
    private static let secondsBetweenVisits = 75.0
    private static let secondsBeforeMovingWindow = 2.0

    private var drifts: [CGWindowID: WindowDrift] = [:]
    private var windows: [DesktopWindow] = []
    private var wasMoving = false

    private var visit: Visit?
    private var nextVisit = Date() + secondsBeforeFirstVisit
    private var wasVisitCutShort = false

    var animal = Animal.raccoon {
        didSet { if animal != oldValue && visit != nil { cutVisitShort() } }
    }

    // MARK: Snow

    func update(_ windows: [DesktopWindow], on hosts: [SnowHost], showsDrifts: Bool, isMoving: Bool) {
        guard windows != self.windows || isMoving != wasMoving else { return }
        redraw(windows, on: hosts, showsDrifts: showsDrifts, isMoving: isMoving)
    }

    func redraw(_ windows: [DesktopWindow], on hosts: [SnowHost], showsDrifts: Bool, isMoving: Bool = false) {
        self.windows = windows
        wasMoving = isMoving
        let frames = windows.map(\.frame)
        CATransaction.withoutAnimation {
            drifts.values.forEach { $0.isHidden = true }
            hosts.forEach { $0.hideGround(behind: frames) }
            guard showsDrifts else { return }
            for (order, window) in windows.enumerated() {
                guard let host = hosts.max(by: { $0.overlap(with: window.frame) < $1.overlap(with: window.frame) }),
                      host.overlap(with: window.frame) > 0 else { continue }
                let drift = drifts[window.id] ?? WindowDrift(windowWidth: window.frame.width)
                drifts[window.id] = drift
                drift.lastSeen = Date()
                drift.place(on: window.frame, behind: Array(frames[..<order]), in: host, isMoving: isMoving)
            }
        }
    }

    func grow(by depth: CGFloat, wind: Wind) {
        for drift in drifts.values where !drift.isHidden {
            drift.pile.grow(by: depth, wind: wind)
        }
        forgetClosedWindows()
    }

    func dropSnow(from window: CGWindowID) {
        CATransaction.withoutAnimation { drifts[window]?.crumble() }
    }

    func clear() {
        drifts.values.forEach { $0.pile.clear() }
    }

    /// A window that is minimised or on another Space cannot be told apart from a closed one,
    /// so its snow is kept for a while.
    private func forgetClosedWindows() {
        let now = Date()
        for window in windows { drifts[window.id]?.lastSeen = now }
        for (id, drift) in drifts where now.timeIntervalSince(drift.lastSeen) > Self.secondsToKeepUnseenSnow {
            drift.removeFromHost()
            drifts[id] = nil
        }
    }

    // MARK: Sweeping

    func sendSweeperIfDue() {
        guard Date() > nextVisit else { return }
        sendSweeper { drift in
            wasVisitCutShort || drift.pile.averageDepth > 0.12 * drift.pile.maxDepth
        }
    }

    func sendSweeperNow() {
        sendSweeper { _ in true }
    }

    private func sendSweeper(where needsSweeping: (WindowDrift) -> Bool) {
        guard visit == nil else { return }
        let window = windows.first { window in
            guard let drift = drifts[window.id] else { return false }
            return !drift.isHidden && drift.visibleShare > 0.6 && needsSweeping(drift)
        }
        guard let window, let drift = drifts[window.id] else { return }

        let sweeper = Sweeper(animal, edgeWidth: window.frame.width, goesRight: .random(),
                              scale: drift.isHanging ? 0.6 : 0.85)
        drift.welcome(sweeper)
        wasVisitCutShort = false
        let frameDuration = 1.0 / 30
        let timer = Timer(timeInterval: frameDuration, repeats: true) { [weak self] _ in
            self?.advanceVisit(by: frameDuration)
        }
        RunLoop.main.add(timer, forMode: .common)
        visit = Visit(sweeper: sweeper, window: window.id, timer: timer)
    }

    func advanceVisit(by seconds: CGFloat) {
        guard let visit else { return }
        guard !visit.sweeper.isDone else { return endVisit() }
        guard let drift = drifts[visit.window], !drift.isHidden else { return cutVisitShort() }

        let secondsOutOfSight = drift.isSweeperVisible ? 0 : visit.secondsOutOfSight + seconds
        self.visit?.secondsOutOfSight = secondsOutOfSight
        guard secondsOutOfSight < 1 else { return cutVisitShort() }
        CATransaction.withoutAnimation { drift.advanceSweeper(by: seconds) }
    }

    func endVisit() {
        leaveWindow()
        wasVisitCutShort = false
        nextVisit = Date() + Self.secondsBetweenVisits
    }

    /// The animal soon carries on at another window.
    private func cutVisitShort() {
        leaveWindow()
        wasVisitCutShort = true
        nextVisit = Date() + Self.secondsBeforeMovingWindow
    }

    private func leaveWindow() {
        guard let visit else { return }
        visit.timer.invalidate()
        drifts[visit.window]?.dismissSweeper()
        self.visit = nil
    }
}
