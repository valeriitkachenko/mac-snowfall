import QuartzCore

/// Snow that breaks into clumps, which drop, scatter and fade.
enum CrumblingSnow {
    private static let clumpWidth: CGFloat = 11
    private static let duration = 0.65
    private static let latestStart = 0.14

    static func fall(_ snow: CGImage, from frame: CGRect, isUpsideDown: Bool, in host: CALayer) {
        let group = CALayer()
        host.addSublayer(group)
        let count = max(4, min(110, Int(frame.width / clumpWidth)))
        let width = frame.width / CGFloat(count)
        let now = CACurrentMediaTime()
        for index in 0 ..< count {
            let clump = CALayer()
            clump.contents = snow
            clump.contentsRect = CGRect(x: CGFloat(index) / CGFloat(count), y: 0, width: 1 / CGFloat(count), height: 1)
            clump.cornerRadius = 4
            clump.masksToBounds = true
            clump.bounds = CGRect(x: 0, y: 0, width: width, height: frame.height)
            clump.position = CGPoint(x: frame.minX + (CGFloat(index) + 0.5) * width, y: frame.midY)
            if isUpsideDown { clump.setAffineTransform(CGAffineTransform(scaleX: 1, y: -1)) }
            clump.opacity = 0
            let animation = fallAnimation()
            animation.beginTime = now + .random(in: 0 ... latestStart)
            clump.add(animation, forKey: "fall")
            group.addSublayer(clump)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { group.removeFromSuperlayer() }
    }

    private static func fallAnimation() -> CAAnimationGroup {
        let drop = CABasicAnimation(keyPath: "position.y")
        drop.byValue = -CGFloat.random(in: 70 ... 230)
        drop.timingFunction = CAMediaTimingFunction(name: .easeIn)

        let scatter = CABasicAnimation(keyPath: "position.x")
        scatter.byValue = CGFloat.random(in: -14 ... 14)

        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [1, 1, 0]
        fade.keyTimes = [0, 0.45, 1]

        let tumble = CABasicAnimation(keyPath: "transform.rotation.z")
        tumble.byValue = CGFloat.random(in: -2.5 ... 2.5)

        let all = CAAnimationGroup()
        all.animations = [drop, scatter, fade, tumble]
        all.duration = duration
        all.fillMode = .backwards
        return all
    }
}
