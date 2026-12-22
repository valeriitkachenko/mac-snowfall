import CoreGraphics

struct AnimalPalette {
    let lightFur, shadedFur, paleFur, markings, outline: CGColor
    let scarf, scarfStripe, sweater, sweaterPattern: CGColor

    static func of(_ animal: Animal) -> AnimalPalette {
        switch animal {
        case .raccoon: raccoon
        case .cat: cat
        case .bear: bear
        case .deer: deer
        }
    }

    private static let raccoon = AnimalPalette(
        lightFur: .hex(0xB9B2AC), shadedFur: .hex(0x9C948F), paleFur: .hex(0xF5EDE2),
        markings: .hex(0x6F6764), outline: .hex(0x5E5652),
        scarf: .hex(0xC4574A), scarfStripe: .hex(0xF0D9C4),
        sweater: .hex(0xE0AE55), sweaterPattern: .hex(0xF6E3BC))

    private static let cat = AnimalPalette(
        lightFur: .hex(0xF0B982), shadedFur: .hex(0xE09F63), paleFur: .hex(0xFBEFDD),
        markings: .hex(0xC67F45), outline: .hex(0x8E5B34),
        scarf: .hex(0x4F8F8B), scarfStripe: .hex(0xD9E8DD),
        sweater: .hex(0xF3E6D0), sweaterPattern: .hex(0x7FB0A8))

    private static let bear = AnimalPalette(
        lightFur: .hex(0xB08764), shadedFur: .hex(0x96704F), paleFur: .hex(0xE6CDAA),
        markings: .hex(0x7D5B3F), outline: .hex(0x5C4230),
        scarf: .hex(0x5B7FA8), scarfStripe: .hex(0xEAE6DA),
        sweater: .hex(0x6F9166), sweaterPattern: .hex(0xE9E8CF))

    private static let deer = AnimalPalette(
        lightFur: .hex(0xCFA57C), shadedFur: .hex(0xB58A60), paleFur: .hex(0xF8EBD8),
        markings: .hex(0x7C5A3E), outline: .hex(0x71523A),
        scarf: .hex(0x54855F), scarfStripe: .hex(0xEFE3C2),
        sweater: .hex(0xBF4F47), sweaterPattern: .hex(0xF8E9D6))
}
