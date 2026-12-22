import Combine
import Foundation

/// Everything the user can change. Saved at once and remembered between launches,
/// except for whether it is snowing: opening the app always starts the snow.
final class Settings: ObservableObject {
    enum Change { case snow, sweeper }
    var onChange: ((Change) -> Void)?

    @Published var snowing = true { didSet { changed(oldValue != snowing) } }
    @Published var style = FlakeStyle.soft { didSet { changed(oldValue != style) } }
    @Published var flakeSize = FlakeSize.medium { didSet { changed(oldValue != flakeSize) } }
    @Published var amount = Amount.medium { didSet { changed(oldValue != amount) } }
    @Published var wind = Wind.calm { didSet { changed(oldValue != wind) } }
    @Published var onWindows = true { didSet { changed(oldValue != onWindows) } }
    @Published var desktopOnly = false { didSet { changed(oldValue != desktopOnly) } }
    @Published var sweeper = true { didSet { changed(oldValue != sweeper, .sweeper) } }
    @Published var animal = Animal.raccoon { didSet { changed(oldValue != animal, .sweeper) } }

    /// Whether snow currently gathers on window tops.
    var ledges: Bool { snowing && onWindows && !desktopOnly }

    private let store = UserDefaults.standard

    init() {
        func pick<T: RawRepresentable>(_ key: String, _ fallback: T) -> T where T.RawValue == Int {
            (store.object(forKey: key) as? Int).flatMap(T.init(rawValue:)) ?? fallback
        }
        style = pick("style", style)
        flakeSize = pick("flakeSize", flakeSize)
        amount = pick("amount", amount)
        wind = pick("wind", wind)
        onWindows = store.object(forKey: "onWindows") as? Bool ?? onWindows
        desktopOnly = store.object(forKey: "desktopOnly") as? Bool ?? desktopOnly
        sweeper = store.object(forKey: "raccoon") as? Bool ?? sweeper
        animal = pick("animal", animal)
    }

    private func changed(_ really: Bool, _ what: Change = .snow) {
        guard really else { return }
        store.set(style.rawValue, forKey: "style")
        store.set(flakeSize.rawValue, forKey: "flakeSize")
        store.set(amount.rawValue, forKey: "amount")
        store.set(wind.rawValue, forKey: "wind")
        store.set(onWindows, forKey: "onWindows")
        store.set(desktopOnly, forKey: "desktopOnly")
        store.set(sweeper, forKey: "raccoon")
        store.set(animal.rawValue, forKey: "animal")
        onChange?(what)
    }
}
