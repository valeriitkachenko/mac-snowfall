import AppKit

/// A window of another app. Only its position and size are read, which needs no
/// Screen Recording permission.
struct DesktopWindow: Equatable {
    let id: CGWindowID
    /// In AppKit's screen coordinates: the origin is the bottom left of the main display.
    let frame: CGRect
}

extension DesktopWindow {
    private typealias Info = [String: Any]

    private init?(_ info: Info, mainDisplayHeight: CGFloat) {
        guard let id = info[kCGWindowNumber as String] as? Int,
              let bounds = info[kCGWindowBounds as String] as? NSDictionary,
              let flipped = CGRect(dictionaryRepresentation: bounds) else { return nil }
        self.id = CGWindowID(id)
        frame = CGRect(x: flipped.minX, y: mainDisplayHeight - flipped.maxY,
                       width: flipped.width, height: flipped.height)
    }

    private static var mainDisplayHeight: CGFloat? { NSScreen.screens.first?.frame.height }

    /// Ordinary windows of other apps, front to back.
    static func allOnScreen() -> [DesktopWindow] {
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        guard let infos = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [Info],
              let mainDisplayHeight else { return [] }
        return infos
            .filter(isOrdinaryWindowOfAnotherApp)
            .compactMap { DesktopWindow($0, mainDisplayHeight: mainDisplayHeight) }
            .filter { $0.frame.width >= 140 && $0.frame.height >= 60 }
    }

    private static func isOrdinaryWindowOfAnotherApp(_ info: Info) -> Bool {
        let normalLayer = 0
        return info[kCGWindowLayer as String] as? Int == normalLayer
            && info[kCGWindowOwnerPID as String] as? Int32 != ProcessInfo.processInfo.processIdentifier
            && info[kCGWindowAlpha as String] as? Double ?? 1 > 0.1
    }

    /// The same windows where they are now, or nil if any has left the screen.
    /// Much faster than listing every window again.
    static func refresh(_ windows: [DesktopWindow]) -> [DesktopWindow]? {
        guard !windows.isEmpty, let mainDisplayHeight else { return windows }
        var ids = windows.map { UnsafeRawPointer(bitPattern: UInt($0.id)) }
        guard let array = CFArrayCreate(nil, &ids, ids.count, nil),
              let infos = CGWindowListCreateDescriptionFromArray(array) as? [Info] else { return nil }
        let onScreen = infos
            .filter { $0[kCGWindowIsOnscreen as String] as? Bool == true }
            .compactMap { DesktopWindow($0, mainDisplayHeight: mainDisplayHeight) }
        let current = Dictionary(onScreen.map { ($0.id, $0) }, uniquingKeysWith: { $1 })
        guard current.count == windows.count else { return nil }
        return windows.map { current[$0.id] ?? $0 }
    }
}
