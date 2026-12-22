import CoreGraphics

/// Works out where window snow belongs from moment to moment.
///
/// Reported window positions run a frame or two late, so while a window is dragged its
/// snow follows the pointer instead. When a window changes size by itself, as it does
/// while minimising, its snow falls off rather than being dragged along.
struct WindowMotion {
    struct Moment {
        let time: Double
        let pointer: CGPoint
        let isMousePressed: Bool
        let frameDuration: Double
        /// How long until the next frame is on screen.
        let displayDelay: Double
    }

    struct Result {
        /// Where to draw snow, front to back.
        var windows: [DesktopWindow] = []
        var losingSnow: [CGWindowID] = []
        var isMoving = false
    }

    private var tracks: [CGWindowID: Track] = [:]
    private var pointer = PointerHistory()
    private var wasMousePressed = false

    mutating func step(_ windows: [DesktopWindow], at moment: Moment) -> Result {
        pointer.record(moment.pointer)
        let openIDs = Set(windows.map(\.id))
        tracks = tracks.filter { openIDs.contains($0.key) }

        var result = Result()
        for window in windows {
            var track = tracks[window.id] ?? Track(frame: window.frame)
            track.update(frame: window.frame, at: moment)
            track.updateGrab(at: moment, isNewPress: !wasMousePressed, isPointerStill: pointer.isStill)
            if track.isResizingItself {
                if track.shouldLoseSnow {
                    track.hasLostSnow = true
                    result.losingSnow.append(window.id)
                }
                track.settleIfDone(at: moment)
            } else {
                track.snowFrame = track.frameFollowing(pointer, at: moment)
            }
            if track.isResizingItself || moment.time - track.lastChange < 0.3 { result.isMoving = true }
            if !track.hasLostSnow {
                result.windows.append(DesktopWindow(id: window.id, frame: track.snowFrame))
            }
            tracks[window.id] = track
        }
        wasMousePressed = moment.isMousePressed
        return result
    }
}

private struct PointerHistory {
    private(set) var newestFirst: [CGPoint] = []

    mutating func record(_ point: CGPoint) {
        newestFirst.insert(point, at: 0)
        if newestFirst.count > 6 { newestFirst.removeLast() }
    }

    var isStill: Bool {
        newestFirst.count > 4 && newestFirst.prefix(5).allSatisfy { $0 == newestFirst[0] }
    }

    func speed(along axis: KeyPath<CGPoint, CGFloat>, frameDuration: Double) -> CGFloat {
        guard newestFirst.count > 2 else { return 0 }
        return (newestFirst[0][keyPath: axis] - newestFirst[2][keyPath: axis]) / (2 * frameDuration)
    }
}

private struct Track {
    private struct Grab {
        let windowOrigin: CGPoint
        let pointer: CGPoint
    }

    var snowFrame: CGRect
    var hasLostSnow = false
    private(set) var lastChange = 0.0
    private var reportedFrame: CGRect
    private var resizesWithoutMouse = 0
    private var grab: Grab?

    var isResizingItself: Bool { resizesWithoutMouse > 0 }
    var shouldLoseSnow: Bool { resizesWithoutMouse >= 3 && !hasLostSnow }

    init(frame: CGRect) {
        snowFrame = frame
        reportedFrame = frame
    }

    mutating func update(frame: CGRect, at moment: WindowMotion.Moment) {
        guard frame != reportedFrame else { return }
        let isResized = abs(frame.width - reportedFrame.width) > 0.5
            || abs(frame.height - reportedFrame.height) > 0.5
        if isResized {
            grab = nil
            if !moment.isMousePressed { resizesWithoutMouse += 1 }
        }
        reportedFrame = frame
        lastChange = moment.time
    }

    /// A pointer resting mid-drag gives the late window reports time to catch up, so the grab
    /// is measured afresh.
    mutating func updateGrab(at moment: WindowMotion.Moment, isNewPress: Bool, isPointerStill: Bool) {
        if !moment.isMousePressed {
            grab = nil
        } else if isNewPress || (isPointerStill && grab != nil) {
            grab = Grab(windowOrigin: reportedFrame.origin, pointer: moment.pointer)
        }
    }

    mutating func settleIfDone(at moment: WindowMotion.Moment) {
        guard moment.time - lastChange > (hasLostSnow ? 0.25 : 0.1) else { return }
        resizesWithoutMouse = 0
        hasLostSnow = false
        snowFrame = reportedFrame
    }

    func frameFollowing(_ pointer: PointerHistory, at moment: WindowMotion.Moment) -> CGRect {
        guard let grab, reportedFrame.origin != grab.windowOrigin else { return reportedFrame }

        func predicted(_ axis: KeyPath<CGPoint, CGFloat>) -> CGFloat {
            let reported = reportedFrame.origin[keyPath: axis]
            let offsetFromPointer = grab.windowOrigin[keyPath: axis] - grab.pointer[keyPath: axis]
            // False when something holds the window back, such as the menu bar.
            let isWindowFollowingPointer = pointer.newestFirst.contains {
                abs($0[keyPath: axis] + offsetFromPointer - reported) < 1.5
            }
            guard isWindowFollowingPointer else { return reported }
            let speed = pointer.speed(along: axis, frameDuration: moment.frameDuration)
            return moment.pointer[keyPath: axis] + offsetFromPointer + speed * moment.displayDelay
        }
        return CGRect(origin: CGPoint(x: predicted(\.x), y: predicted(\.y)), size: reportedFrame.size)
    }
}
