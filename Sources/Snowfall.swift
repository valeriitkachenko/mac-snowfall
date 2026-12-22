import QuartzCore

extension CAEmitterLayer {
    static func snowfall(size: CGSize, amount: Amount, wind: Wind,
                         flakeSize: FlakeSize, style: FlakeStyle) -> CAEmitterLayer {
        let sidewaysDrift = tan(wind.tilt) * size.height
        let lineWidth = size.width * 1.12 + abs(sidewaysDrift)
        let emitter = CAEmitterLayer()
        emitter.frame = CGRect(origin: .zero, size: size)
        emitter.emitterShape = .line
        emitter.emitterPosition = CGPoint(x: (size.width - sidewaysDrift) / 2, y: size.height + 40)
        emitter.emitterSize = CGSize(width: lineWidth, height: 1)
        emitter.seed = .random(in: .min ... .max)

        let lineWidthForListedRates: CGFloat = 2592
        let rate = amount.multiplier * lineWidth / lineWidthForListedRates / CGFloat(style.images.count)
        emitter.emitterCells = SnowDepth.farToNear.flatMap { depth in
            style.images.map { image in
                let cell = CAEmitterCell()
                cell.contents = image
                cell.contentsScale = FlakeArt.pixelsPerPoint
                cell.color = CGColor(red: 1, green: 1, blue: 1, alpha: depth.opacity)
                cell.scale = depth.scale * flakeSize.multiplier * style.multiplier
                cell.scaleRange = cell.scale * 0.35
                cell.spinRange = style.spinRange
                cell.birthRate = Float(depth.flakesPerSecond * rate)
                cell.velocity = depth.speed
                cell.velocityRange = depth.speed * 0.25
                // A line emitter measures this angle from straight down, not from the x axis.
                cell.emissionLongitude = wind.tilt
                cell.emissionRange = .pi / 10
                let slowestFall = depth.speed * 0.75 * cos(abs(wind.tilt) + 0.16)
                cell.lifetime = Float((size.height + 80) / slowestFall)
                return cell
            }
        }
        startWithFullSky(emitter)
        return emitter
    }

    private static func startWithFullSky(_ emitter: CAEmitterLayer) {
        emitter.beginTime = CACurrentMediaTime() - 40
    }
}
