import QuartzCore

/// Fairy lights around every window.
final class WindowLights {
    private var strings: [CGWindowID: FairyLights] = [:]
    private var look: LightsLook?

    func update(_ windows: [DesktopWindow], on hosts: [SnowHost], look: LightsLook) {
        CATransaction.withoutAnimation {
            if look != self.look { remove(strings) }
            self.look = look

            let frames = windows.map(\.frame)
            var unused = strings
            for (order, window) in windows.enumerated() {
                guard let host = hosts.mostCovered(by: window.frame) else { continue }
                let lights = strings[window.id] ?? FairyLights(look: look)
                strings[window.id] = lights
                unused[window.id] = nil
                lights.place(on: window.frame, behind: Array(frames[..<order]), in: host)
            }
            remove(unused)
        }
    }

    private func remove(_ unwanted: [CGWindowID: FairyLights]) {
        for (id, lights) in unwanted {
            lights.layer.removeFromSuperlayer()
            strings[id] = nil
        }
    }
}
