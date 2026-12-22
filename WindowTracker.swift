import AppKit

/// Works out where window snow belongs from moment to moment.
///
/// Reported window positions run a frame or two late, so while a window is dragged its
/// snow follows the pointer instead. When a window changes size by itself, as it does
/// while minimising, its snow is let go rather than dragged along.
struct WindowMotion {
    private struct Track {
        var shown: CGRect
        var real: CGRect
        var changed = 0.0          // when it last moved or resized
        var steps = 0              // size changes in a row without the mouse
        var fell = false
        var grabbed: CGPoint?      // its origin and the pointer when the drag began
        var pointer = CGPoint.zero
    }
    private var tracks: [CGWindowID: Track] = [:]
    private var pointers: [CGPoint] = []       // newest first
    private var wasPressed = false

    struct Result {
        var windows: [DesktopWindow] = []      // where to draw snow, front to back
        var falling: [CGWindowID] = []         // windows whose snow drops now
        var busy = false                       // something is moving or settling
    }

    mutating func step(_ real: [DesktopWindow], pointer: CGPoint, pressed: Bool,
                       now: Double, lead: Double, frame: Double) -> Result {
        var result = Result()
        pointers.insert(pointer, at: 0)
        if pointers.count > 6 { pointers.removeLast() }
        let still = pointers.count > 4 && pointers.prefix(5).allSatisfy { $0 == pointer }
        let ids = Set(real.map(\.id))
        tracks = tracks.filter { ids.contains($0.key) }

        for window in real {
            let r = window.frame
            var t = tracks[window.id] ?? Track(shown: r, real: r)
            if r != t.real {
                let resized = abs(r.width - t.real.width) > 0.5 || abs(r.height - t.real.height) > 0.5
                if resized && !pressed { t.steps += 1 }
                if resized { t.grabbed = nil }
                t.real = r
                t.changed = now
            }
            if pressed && (!wasPressed || (still && t.grabbed != nil)) {
                t.grabbed = r.origin
                t.pointer = pointer
            } else if !pressed {
                t.grabbed = nil
            }

            if t.steps > 0 {
                // Resizing by itself: hold the snow still, and drop it if this goes on.
                if t.steps >= 3 && !t.fell {
                    t.fell = true
                    result.falling.append(window.id)
                }
                if now - t.changed > (t.fell ? 0.25 : 0.1) {
                    t.steps = 0
                    t.fell = false
                    t.shown = r
                }
            } else {
                t.shown = r
                if let grabbed = t.grabbed, r.origin != grabbed {
                    func follow(_ real: CGFloat, _ from: CGFloat, _ axis: (CGPoint) -> CGFloat) -> CGFloat {
                        // Trust the pointer only while the window really is going its way,
                        // not when it is held back by the menu bar, for example.
                        let start = axis(t.pointer)
                        guard pointers.contains(where: { abs(from + axis($0) - start - real) < 1.5 }) else { return real }
                        let speed = pointers.count > 2 ? (axis(pointers[0]) - axis(pointers[2])) / (2 * frame) : 0
                        return from + axis(pointer) - start + speed * lead
                    }
                    t.shown.origin = CGPoint(x: follow(r.minX, grabbed.x) { $0.x },
                                             y: follow(r.minY, grabbed.y) { $0.y })
                }
            }
            if t.steps > 0 || now - t.changed < 0.3 { result.busy = true }
            tracks[window.id] = t
            if !t.fell { result.windows.append(DesktopWindow(id: window.id, frame: t.shown)) }
        }
        wasPressed = pressed
        return result
    }
}

/// Watches the real windows: lightly while nothing moves, on every screen refresh when something does.
final class WindowTracker: NSObject {
    /// Called with where the snow goes; `live` while windows are still moving.
    var onChange: ((WindowMotion.Result, _ live: Bool) -> Void)?
    var isOn = true

    private var motion = WindowMotion()
    private var known: [DesktopWindow] = []
    private var ticks = 0
    private var alertUntil = 0.0
    private var link: CADisplayLink?
    private var wasLive = false
    private var monitors: [Any] = []

    func start() {
        let timer = Timer(timeInterval: 1.0 / 30, repeats: true) { [weak self] _ in
            guard let self, link?.isPaused ?? true else { return }
            tick(lead: 0, frame: 1.0 / 30, listEvery: 6)
        }
        RunLoop.main.add(timer, forMode: .common)
        // Clicks can raise, drag or minimise a window, so look closely right after one.
        if let clicks = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .leftMouseUp], handler: { [weak self] _ in
            self?.lookNow()
        }) { monitors.append(clicks) }
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didActivateApplicationNotification, NSWorkspace.activeSpaceDidChangeNotification,
                     NSWorkspace.didHideApplicationNotification] {
            center.addObserver(self, selector: #selector(lookNow), name: name, object: nil)
        }
    }

    @objc func lookNow() {
        guard isOn else { return }
        alertUntil = CACurrentMediaTime() + 0.5
        known = openWindows()
        tick(lead: 0, frame: 1.0 / 30, listEvery: 0)
        speedUp()
    }

    private func speedUp() {
        if link == nil {
            link = NSScreen.main?.displayLink(target: self, selector: #selector(refresh(_:)))
            link?.add(to: .main, forMode: .common)
        }
        link?.isPaused = false
    }

    @objc private func refresh(_ link: CADisplayLink) {
        let now = CACurrentMediaTime()
        tick(lead: min(0.02, max(0, link.targetTimestamp - now)), frame: max(0.004, link.duration), listEvery: 12)
    }

    private func tick(lead: Double, frame: Double, listEvery: Int) {
        guard isOn else { link?.isPaused = true; return }
        ticks += 1
        // The full list is slow to read. Between times, only ask about windows we know.
        if listEvery > 0 && ticks % listEvery == 0 {
            known = openWindows()
        } else if let fresh = currentFrames(of: known) {
            known = fresh
        } else {
            known = openWindows()       // one has gone
        }
        let now = CACurrentMediaTime()
        let pressed = NSEvent.pressedMouseButtons & 1 == 1
        let result = motion.step(known, pointer: NSEvent.mouseLocation, pressed: pressed,
                                 now: now, lead: lead, frame: frame)
        let live = result.busy
        onChange?(result, live)
        if live || pressed || now < alertUntil { speedUp() } else { link?.isPaused = true }
    }
}

/// Fresh positions for windows already listed, or nil if any has left the screen.
private func currentFrames(of windows: [DesktopWindow]) -> [DesktopWindow]? {
    guard !windows.isEmpty, let mainHeight = NSScreen.screens.first?.frame.height else { return windows }
    var ids = windows.map { UnsafeRawPointer(bitPattern: UInt($0.id)) }
    guard let array = CFArrayCreate(nil, &ids, ids.count, nil),
          let infos = CGWindowListCreateDescriptionFromArray(array) as? [[String: Any]] else { return nil }
    var frames: [CGWindowID: CGRect] = [:]
    for info in infos {
        guard info[kCGWindowIsOnscreen as String] as? Bool == true,
              let id = info[kCGWindowNumber as String] as? Int,
              let dict = info[kCGWindowBounds as String] as? NSDictionary,
              let r = CGRect(dictionaryRepresentation: dict) else { continue }
        frames[CGWindowID(id)] = CGRect(x: r.minX, y: mainHeight - r.maxY, width: r.width, height: r.height)
    }
    guard frames.count == windows.count else { return nil }
    return windows.map { DesktopWindow(id: $0.id, frame: frames[$0.id] ?? $0.frame) }
}
