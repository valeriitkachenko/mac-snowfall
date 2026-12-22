import Combine
import Foundation

/// Everything the user can change. All of it is remembered between launches except
/// `isSnowing`: opening the app always starts the snow.
final class Settings: ObservableObject {
    enum Change { case snow, sweeper }

    private enum Key: String {
        case style, flakeSize, amount, wind, animal
        case snowsOnWindows = "onWindows"
        case staysBehindWindows = "desktopOnly"
        case sweepsWindows = "raccoon"

        var change: Change {
            switch self {
            case .sweepsWindows, .animal: .sweeper
            default: .snow
            }
        }
    }

    var onChange: ((Change) -> Void)?

    @Published var isSnowing = true {
        didSet { if isSnowing != oldValue { onChange?(.snow) } }
    }
    @Published var style = FlakeStyle.soft {
        didSet { save(style, as: .style, replacing: oldValue) }
    }
    @Published var flakeSize = FlakeSize.medium {
        didSet { save(flakeSize, as: .flakeSize, replacing: oldValue) }
    }
    @Published var amount = Amount.medium {
        didSet { save(amount, as: .amount, replacing: oldValue) }
    }
    @Published var wind = Wind.calm {
        didSet { save(wind, as: .wind, replacing: oldValue) }
    }
    @Published var snowsOnWindows = true {
        didSet { save(snowsOnWindows, as: .snowsOnWindows, replacing: oldValue) }
    }
    @Published var staysBehindWindows = false {
        didSet { save(staysBehindWindows, as: .staysBehindWindows, replacing: oldValue) }
    }
    @Published var sweepsWindows = true {
        didSet { save(sweepsWindows, as: .sweepsWindows, replacing: oldValue) }
    }
    @Published var animal = Animal.raccoon {
        didSet { save(animal, as: .animal, replacing: oldValue) }
    }

    var isSnowingOverWindows: Bool { isSnowing && !staysBehindWindows }
    var isSnowGatheringOnWindows: Bool { isSnowingOverWindows && snowsOnWindows }

    private let store = UserDefaults.standard

    init() {
        style = saved(.style) ?? style
        flakeSize = saved(.flakeSize) ?? flakeSize
        amount = saved(.amount) ?? amount
        wind = saved(.wind) ?? wind
        snowsOnWindows = saved(.snowsOnWindows) ?? snowsOnWindows
        staysBehindWindows = saved(.staysBehindWindows) ?? staysBehindWindows
        sweepsWindows = saved(.sweepsWindows) ?? sweepsWindows
        animal = saved(.animal) ?? animal
    }

    private func saved(_ key: Key) -> Bool? {
        store.object(forKey: key.rawValue) as? Bool
    }

    private func saved<Option: SnowOption>(_ key: Key) -> Option? {
        (store.object(forKey: key.rawValue) as? Int).flatMap(Option.init(rawValue:))
    }

    private func save<Option: SnowOption>(_ option: Option, as key: Key, replacing old: Option) {
        save(option.rawValue, as: key, replacing: old.rawValue)
    }

    private func save<Value: Equatable>(_ value: Value, as key: Key, replacing old: Value) {
        guard value != old else { return }
        store.set(value, forKey: key.rawValue)
        onChange?(key.change)
    }
}
