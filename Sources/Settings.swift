import Combine
import Foundation

/// Everything the user can change. All of it is remembered between launches except
/// `isSnowing`: opening the app always starts the snow.
final class Settings: ObservableObject {
    enum Change { case snow, lights, sweeper }

    private enum Key: String {
        case style, flakeSize, amount, wind, animal
        case hasFairyLights, lightStyle, lightSize, twinkle, lightSides
        case snowsOnWindows = "onWindows"
        case staysBehindWindows = "desktopOnly"
        case sweepsWindows = "raccoon"

        var change: Change {
            switch self {
            case .style, .flakeSize, .amount, .wind, .snowsOnWindows, .staysBehindWindows: .snow
            case .hasFairyLights, .lightStyle, .lightSize, .twinkle, .lightSides: .lights
            case .sweepsWindows, .animal: .sweeper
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
    @Published var hasFairyLights = true {
        didSet { save(hasFairyLights, as: .hasFairyLights, replacing: oldValue) }
    }
    @Published var lightStyle = LightStyle.classic {
        didSet { save(lightStyle, as: .lightStyle, replacing: oldValue) }
    }
    @Published var lightSize = LightSize.medium {
        didSet { save(lightSize, as: .lightSize, replacing: oldValue) }
    }
    @Published var twinkle = Twinkle.gentle {
        didSet { save(twinkle, as: .twinkle, replacing: oldValue) }
    }
    @Published var lightSides = WindowSides.all {
        didSet { save(lightSides, as: .lightSides, replacing: oldValue) }
    }
    @Published var sweepsWindows = true {
        didSet { save(sweepsWindows, as: .sweepsWindows, replacing: oldValue) }
    }
    @Published var animal = Animal.raccoon {
        didSet { save(animal, as: .animal, replacing: oldValue) }
    }

    var isSnowingOverWindows: Bool { isSnowing && !staysBehindWindows }
    var isSnowGatheringOnWindows: Bool { isSnowingOverWindows && snowsOnWindows }

    var lightsLook: LightsLook {
        LightsLook(style: lightStyle, size: lightSize, twinkle: twinkle, sides: lightSides)
    }

    private let store = UserDefaults.standard

    init() {
        style = saved(.style) ?? style
        flakeSize = saved(.flakeSize) ?? flakeSize
        amount = saved(.amount) ?? amount
        wind = saved(.wind) ?? wind
        snowsOnWindows = saved(.snowsOnWindows) ?? snowsOnWindows
        staysBehindWindows = saved(.staysBehindWindows) ?? staysBehindWindows
        hasFairyLights = saved(.hasFairyLights) ?? hasFairyLights
        lightStyle = saved(.lightStyle) ?? lightStyle
        lightSize = saved(.lightSize) ?? lightSize
        twinkle = saved(.twinkle) ?? twinkle
        lightSides = saved(.lightSides) ?? lightSides
        sweepsWindows = saved(.sweepsWindows) ?? sweepsWindows
        animal = saved(.animal) ?? animal
    }

    private func saved(_ key: Key) -> Bool? {
        store.object(forKey: key.rawValue) as? Bool
    }

    private func saved<Option: RawRepresentable>(_ key: Key) -> Option? where Option.RawValue == Int {
        (store.object(forKey: key.rawValue) as? Int).flatMap(Option.init(rawValue:))
    }

    private func save<Option: RawRepresentable & Equatable>(_ option: Option, as key: Key, replacing old: Option)
        where Option.RawValue == Int {
        save(option.rawValue, as: key, replacing: old.rawValue)
    }

    private func save<Value: Equatable>(_ value: Value, as key: Key, replacing old: Value) {
        guard value != old else { return }
        store.set(value, forKey: key.rawValue)
        onChange?(key.change)
    }
}
