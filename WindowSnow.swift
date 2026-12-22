import AppKit

struct DesktopWindow: Equatable {
    let id: CGWindowID
    let frame: CGRect   // global, origin at the bottom left of the main display
}

/// Ordinary windows of other apps, front to back. Reads only position and size,
/// which needs no Screen Recording permission.
func openWindows() -> [DesktopWindow] {
    let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
    guard let list = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]],
          let mainHeight = NSScreen.screens.first?.frame.height else { return [] }
    let me = Int(ProcessInfo.processInfo.processIdentifier)
    return list.compactMap { info in
        guard info[kCGWindowLayer as String] as? Int == 0,
              info[kCGWindowOwnerPID as String] as? Int != me,
              (info[kCGWindowAlpha as String] as? Double ?? 1) > 0.1,
              let id = info[kCGWindowNumber as String] as? Int,
              let dict = info[kCGWindowBounds as String] as? NSDictionary,
              let r = CGRect(dictionaryRepresentation: dict),
              r.width >= 140, r.height >= 60 else { return nil }
        return DesktopWindow(id: CGWindowID(id),
                             frame: CGRect(x: r.minX, y: mainHeight - r.maxY,
                                           width: r.width, height: r.height))
    }
}

/// Where window snow is drawn on one display.
struct SnowHost {
    let layer: CALayer
    let frame: CGRect
    let ceiling: CGFloat   // underside of the menu bar
    let ground: CALayer    // the pile along the bottom
}

/// Snow resting on the top edges of windows.
final class WindowSnow {
    private final class Drift {
        let pile: Pile
        let holder = CALayer()
        let mask = CAShapeLayer()
        var lastSeen = Date()
        let stage = CALayer()        // where the animal walks
        let stageMask = CAShapeLayer()
        var stageCovered = false
        var hangs = false
        var openEdge: CGFloat = 0    // share of the top edge not covered by other windows

        init(width: CGFloat) {
            pile = Pile(width: width, onWindow: true)
            holder.addSublayer(pile.layer)
            // Plain clipping is cheap, unlike a mask.
            holder.masksToBounds = true
            stage.masksToBounds = true
        }
    }

    private static let inset: CGFloat = 14   // stay clear of the rounded corners
    private static let depth: CGFloat = 8
    private static let stageHeight: CGFloat = 64
    private static let lip: CGFloat = 5      // for windows right under the menu bar
    private var drifts: [CGWindowID: Drift] = [:]
    private var last: [DesktopWindow] = []
    private var wasLive = false
    private var sweeper: (who: Sweeper, window: CGWindowID)?
    private var sweeperTimer: Timer?
    /// Earliest time for the next visit; the first comes soon after the app opens.
    private var nextVisit = Date() + 20
    var animal = Animal.raccoon {
        didSet { if animal != oldValue && sweeper != nil { dismissSweeper(comingBack: true) } }
    }
    private var interrupted = false          // it still has sweeping to finish somewhere
    private var coveredFor: CGFloat = 0      // seconds it has been out of sight

    /// Moves each drift to its window. Returns whether any window changed.
    @discardableResult
    func update(_ windows: [DesktopWindow], hosts: [SnowHost],
                ledges: Bool = true, live: Bool = false, force: Bool = false) -> Bool {
        if windows == last && !force && live == wasLive { return false }
        wasLive = live
        last = windows
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }

        let now = Date()
        drifts.values.forEach { $0.holder.isHidden = true; $0.stage.isHidden = true }
        for host in hosts { hideGround(of: host, behind: windows) }
        for (order, window) in windows.enumerated() where ledges {
            let f = window.frame
            func overlap(_ h: SnowHost) -> CGFloat {
                let r = h.frame.intersection(f)
                return r.isNull ? 0 : r.width * r.height
            }
            guard let host = hosts.max(by: { overlap($0) < overlap($1) }), overlap(host) > 0
            else { continue }

            let width = f.width - 2 * WindowSnow.inset
            let drift = drifts[window.id] ?? Drift(width: width)
            drifts[window.id] = drift
            drift.lastSeen = now
            // With no room above the window, a thinner lip hangs over its top edge.
            let hangs = host.ceiling - f.maxY < WindowSnow.depth
            drift.hangs = hangs
            drift.pile.maxDepth = hangs ? WindowSnow.lip : WindowSnow.depth
            // Fitting the pile is slow, so wait until the window stops changing.
            if !live { drift.pile.resize(to: width) }

            let height = WindowSnow.depth + 6
            let area = CGRect(x: f.minX + WindowSnow.inset,
                              y: hangs ? f.maxY - height : f.maxY - 1,
                              width: width, height: height)
            drift.pile.layer.setAffineTransform(CGAffineTransform(scaleX: 1, y: hangs ? -1 : 1))
            drift.pile.layer.position = CGPoint(x: 0, y: hangs ? height : 0)
            // Snow is drawn above every window, so cut away what nearer windows cover.
            func uncovered(_ area: CGRect) -> CGPath {
                var visible = CGPath(rect: area, transform: nil)
                for nearer in windows[..<order] where nearer.frame.intersects(area) {
                    visible = visible.subtracting(CGPath(rect: nearer.frame, transform: nil))
                }
                var shift = CGAffineTransform(translationX: -area.minX, y: -area.minY)
                return visible.copy(using: &shift) ?? visible
            }
            let open = uncovered(area)
            drift.mask.path = open
            // Masks cost extra work on every frame, so use them only when something is covered.
            let clear = !windows[..<order].contains { $0.frame.intersects(area) }
            drift.holder.mask = clear ? nil : drift.mask
            drift.pile.isShown = !open.isEmpty
            drift.openEdge = open.isEmpty ? 0 : open.boundingBoxOfPath.width / width

            let stageArea = CGRect(x: f.minX, y: hangs ? f.maxY - WindowSnow.stageHeight : f.maxY,
                                   width: f.width, height: WindowSnow.stageHeight)
            drift.stageMask.path = uncovered(stageArea)
            drift.stageCovered = windows[..<order].contains { $0.frame.intersects(stageArea) }
            drift.stage.frame = stageArea.offsetBy(dx: -host.frame.minX, dy: -host.frame.minY)
            drift.stage.isHidden = false
            drift.stage.mask = sweeper?.window == window.id && drift.stageCovered ? drift.stageMask : nil
            drift.holder.frame = area.offsetBy(dx: -host.frame.minX, dy: -host.frame.minY)
            drift.holder.isHidden = false
            if drift.holder.superlayer !== host.layer {
                host.layer.addSublayer(drift.holder)
                host.layer.addSublayer(drift.stage)
            }
        }
        return true
    }

    /// Leaves out ground snow wherever a window reaches down to it.
    private func hideGround(of host: SnowHost, behind windows: [DesktopWindow]) {
        let strip = CGRect(x: 0, y: -4, width: host.frame.width, height: 40)
        var visible = CGPath(rect: strip, transform: nil)
        var covered = false
        for window in windows {
            let f = window.frame.offsetBy(dx: -host.frame.minX, dy: -host.frame.minY)
            if f.intersects(strip) {
                covered = true
                visible = visible.subtracting(CGPath(rect: f, transform: nil))
            }
        }
        guard covered else { return host.ground.mask = nil }
        let mask = CAShapeLayer()
        mask.path = visible
        host.ground.mask = mask
    }

    /// Lets go of a window's snow: it breaks into clumps and drops from where it lay.
    func drop(_ id: CGWindowID) {
        guard let drift = drifts[id] else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        if let host = drift.holder.superlayer, !drift.holder.isHidden, drift.openEdge > 0.99,
           drift.pile.averageDepth > 0.15, let (image, frame) = drift.pile.snapshot() {
            let group = CALayer()
            host.addSublayer(group)
            let count = max(4, min(110, Int(frame.width / 11)))
            let wide = frame.width / CGFloat(count)
            let start = CACurrentMediaTime()
            for i in 0 ..< count {
                let clump = CALayer()
                clump.contents = image
                clump.contentsRect = CGRect(x: CGFloat(i) / CGFloat(count), y: 0, width: 1 / CGFloat(count), height: 1)
                // Rounded ends, so the clumps do not look cut
                clump.cornerRadius = 4
                clump.masksToBounds = true
                clump.bounds = CGRect(x: 0, y: 0, width: wide, height: frame.height)
                let y = drift.hangs ? drift.holder.frame.maxY - frame.midY : drift.holder.frame.minY + frame.midY
                clump.position = CGPoint(x: drift.holder.frame.minX + frame.minX + (CGFloat(i) + 0.5) * wide, y: y)
                if drift.hangs { clump.setAffineTransform(CGAffineTransform(scaleX: 1, y: -1)) }
                clump.opacity = 0
                let fall = CABasicAnimation(keyPath: "position.y")
                fall.byValue = -CGFloat.random(in: 70 ... 230)
                fall.timingFunction = CAMediaTimingFunction(name: .easeIn)
                let scatter = CABasicAnimation(keyPath: "position.x")
                scatter.byValue = CGFloat.random(in: -14 ... 14)
                let fade = CAKeyframeAnimation(keyPath: "opacity")
                fade.values = [1, 1, 0]
                fade.keyTimes = [0, 0.45, 1]
                let tilt = CABasicAnimation(keyPath: "transform.rotation.z")
                tilt.byValue = CGFloat.random(in: -2.5 ... 2.5)
                let all = CAAnimationGroup()
                all.animations = [fall, scatter, fade, tilt]
                all.duration = 0.65
                all.beginTime = start + .random(in: 0 ... 0.14)
                all.fillMode = .backwards
                clump.add(all, forKey: "fall")
                group.addSublayer(clump)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { group.removeFromSuperlayer() }
        }
        drift.pile.clear()
        drift.holder.isHidden = true
        drift.stage.isHidden = true
    }

    func grow(by depth: CGFloat, wind: CGFloat) {
        for drift in drifts.values where !drift.holder.isHidden {
            drift.pile.grow(by: depth, wind: wind)
        }
        // Keep snow for a while when a window is minimised or on another Space.
        // The list is only re-read on change, so refresh those still on screen.
        let now = Date()
        for window in last { drifts[window.id]?.lastSeen = now }
        for (id, drift) in drifts where now.timeIntervalSince(drift.lastSeen) > 120 {
            drift.holder.removeFromSuperlayer()
            drift.stage.removeFromSuperlayer()
            drifts[id] = nil
        }
    }

    // MARK: Sweeping animal

    /// Sends the animal to a window that has gathered enough snow, now and then.
    func sendSweeperIfNeeded() {
        guard Date() > nextVisit else { return }
        sendSweeper { self.interrupted || $0.pile.averageDepth > 0.12 * $0.pile.maxDepth }
    }

    /// Sends the animal to the frontmost window that has its top edge in view.
    func sendSweeperNow() { sendSweeper { _ in true } }

    private func sendSweeper(where wanted: (Drift) -> Bool) {
        guard sweeper == nil,
              let window = last.first(where: { w in
                  guard let d = drifts[w.id] else { return false }
                  return !d.holder.isHidden && d.openEdge > 0.6 && wanted(d)
              }), let drift = drifts[window.id] else { return }
        // Under the menu bar it hangs upside down over the window, so keep it small.
        let who = Sweeper(animal, width: window.frame.width, goesRight: .random(), size: drift.hangs ? 0.6 : 0.85)
        drift.stage.mask = drift.stageCovered ? drift.stageMask : nil
        drift.stage.addSublayer(who.layer)
        sweeper = (who, window.id)
        interrupted = false
        coveredFor = 0
        let timer = Timer(timeInterval: 1.0 / 30, repeats: true) { [weak self] _ in
            self?.moveSweeper(1.0 / 30)
        }
        RunLoop.main.add(timer, forMode: .common)
        sweeperTimer = timer
    }

    func moveSweeper(_ dt: CGFloat) {
        guard let (who, id) = sweeper else { return }
        guard !who.isDone else { return dismissSweeper() }
        // If its window closes or gets covered, it soon turns up on another one.
        guard let drift = drifts[id], !drift.stage.isHidden else {
            return dismissSweeper(comingBack: true)
        }
        let spot = CGPoint(x: who.layer.position.x, y: WindowSnow.stageHeight / 2)
        let inSight = drift.stageMask.path?.contains(spot) ?? false
        coveredFor = inSight ? 0 : coveredFor + dt
        guard coveredFor < 1 else { return dismissSweeper(comingBack: true) }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        who.tick(dt, width: drift.stage.bounds.width,
                 floor: drift.hangs ? WindowSnow.stageHeight : 0, upsideDown: drift.hangs) { span in
            drift.pile.sweep(span.lowerBound - WindowSnow.inset ... span.upperBound - WindowSnow.inset)
        }
        CATransaction.commit()
    }

    func dismissSweeper(comingBack: Bool = false) {
        sweeperTimer?.invalidate()
        sweeperTimer = nil
        sweeper?.who.layer.removeFromSuperlayer()
        if let id = sweeper?.window { drifts[id]?.stage.mask = nil }
        sweeper = nil
        interrupted = comingBack
        nextVisit = Date() + (comingBack ? 2 : 75)
    }

    func clear() { drifts.values.forEach { $0.pile.clear() } }
}
