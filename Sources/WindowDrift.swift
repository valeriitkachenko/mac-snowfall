import QuartzCore

/// The snow on top of one window, and the stage above it where the animal sweeps.
final class WindowDrift {
    static let stageHeight: CGFloat = 64
    private static let insetFromRoundedCorners: CGFloat = 14
    private static let standingDepth: CGFloat = 8
    private static let hangingDepth: CGFloat = 5
    private static let snowHeight: CGFloat = 14

    let pile: Pile
    var lastSeen = Date()
    /// With no room above the window, the snow hangs over its top edge instead.
    private(set) var isHanging = false
    /// Share of the top edge not covered by other windows.
    private(set) var visibleShare: CGFloat = 0

    private let snow = CALayer()
    private let snowMask = CAShapeLayer()
    private let stage = CALayer()
    private let stageMask = CAShapeLayer()
    private var isStageCovered = false
    private var sweeper: Sweeper?

    var isHidden = false {
        didSet {
            snow.isHidden = isHidden
            stage.isHidden = isHidden
        }
    }

    init(windowWidth: CGFloat) {
        pile = Pile(width: Self.pileWidth(windowWidth), on: .window)
        snow.addSublayer(pile.layer)
        snow.masksToBounds = true
        stage.masksToBounds = true
    }

    private static func pileWidth(_ windowWidth: CGFloat) -> CGFloat {
        windowWidth - 2 * insetFromRoundedCorners
    }

    func removeFromHost() {
        snow.removeFromSuperlayer()
        stage.removeFromSuperlayer()
    }

    // MARK: Following the window

    func place(on window: CGRect, behind nearerWindows: [CGRect], in host: SnowHost, isMoving: Bool) {
        isHanging = host.menuBarBottom - window.maxY < Self.standingDepth
        pile.maxDepth = isHanging ? Self.hangingDepth : Self.standingDepth
        // Fitting the pile is slow, so it waits until the window stops.
        if !isMoving { pile.resize(to: Self.pileWidth(window.width)) }

        placeSnow(on: window, behind: nearerWindows, in: host)
        placeStage(on: window, behind: nearerWindows, in: host)
        isHidden = false
        if snow.superlayer !== host.windowSnow {
            host.windowSnow.addSublayer(snow)
            host.animals.addSublayer(stage)
        }
    }

    private func placeSnow(on window: CGRect, behind nearerWindows: [CGRect], in host: SnowHost) {
        let area = CGRect(x: window.minX + Self.insetFromRoundedCorners,
                          y: isHanging ? window.maxY - Self.snowHeight : window.maxY - 1,
                          width: Self.pileWidth(window.width), height: Self.snowHeight)
        snow.frame = area.offsetBy(dx: -host.frame.minX, dy: -host.frame.minY)
        pile.layer.setAffineTransform(CGAffineTransform(scaleX: 1, y: isHanging ? -1 : 1))
        pile.layer.position = CGPoint(x: 0, y: isHanging ? Self.snowHeight : 0)

        let visiblePart = CGPath.visiblePart(of: area, behind: nearerWindows, relativeTo: area.origin)
        snowMask.path = visiblePart
        // A mask costs extra work on every frame, so it is only used when something is covered.
        snow.mask = nearerWindows.contains { $0.intersects(area) } ? snowMask : nil
        pile.isShown = !visiblePart.isEmpty
        visibleShare = visiblePart.isEmpty ? 0 : visiblePart.boundingBoxOfPath.width / area.width
    }

    private func placeStage(on window: CGRect, behind nearerWindows: [CGRect], in host: SnowHost) {
        let area = CGRect(x: window.minX, y: isHanging ? window.maxY - Self.stageHeight : window.maxY,
                          width: window.width, height: Self.stageHeight)
        stage.frame = area.offsetBy(dx: -host.frame.minX, dy: -host.frame.minY)
        stageMask.path = .visiblePart(of: area, behind: nearerWindows, relativeTo: area.origin)
        isStageCovered = nearerWindows.contains { $0.intersects(area) }
        updateStageMask()
    }

    private func updateStageMask() {
        stage.mask = sweeper != nil && isStageCovered ? stageMask : nil
    }

    // MARK: Sweeping

    func welcome(_ sweeper: Sweeper) {
        self.sweeper = sweeper
        stage.addSublayer(sweeper.layer)
        updateStageMask()
    }

    func dismissSweeper() {
        sweeper?.layer.removeFromSuperlayer()
        sweeper = nil
        updateStageMask()
    }

    var isSweeperVisible: Bool {
        guard let sweeper, let visiblePart = stageMask.path else { return false }
        return visiblePart.contains(CGPoint(x: sweeper.layer.position.x, y: Self.stageHeight / 2))
    }

    func advanceSweeper(by seconds: CGFloat) {
        let edge = Sweeper.Edge(width: stage.bounds.width, height: isHanging ? Self.stageHeight : 0,
                                isUpsideDown: isHanging)
        sweeper?.advance(by: seconds, along: edge) { span in
            pile.sweep(span.lowerBound - Self.insetFromRoundedCorners
                ... span.upperBound - Self.insetFromRoundedCorners)
        }
    }

    // MARK: Falling off

    func crumble() {
        let isFullyVisible = !isHidden && visibleShare > 0.99
        if isFullyVisible, pile.averageDepth > 0.15, let host = snow.superlayer, let (image, frame) = pile.snapshot() {
            let origin = CGPoint(x: snow.frame.minX + frame.minX,
                                 y: isHanging ? snow.frame.maxY - frame.maxY : snow.frame.minY + frame.minY)
            CrumblingSnow.fall(image, from: CGRect(origin: origin, size: frame.size), isUpsideDown: isHanging, in: host)
        }
        pile.clear()
        isHidden = true
    }
}
