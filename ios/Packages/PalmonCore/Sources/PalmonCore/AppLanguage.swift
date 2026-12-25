import Foundation

/// A display preference only; never part of a player's saved progress.
public enum AppLanguage: String, CaseIterable, Sendable {
    case system, de, en, ja, ko, zhHans = "zh-Hans", zhHant = "zh-Hant", th
    public static let preferenceKey = "palmonAppLanguage"
    public static func resolve(_ stored: String?) -> Self {
        stored.flatMap { Self(rawValue: $0) } ?? .system
    }
    public var nativeName: String {
        switch self {
        case .system: return "System language"
        case .de: return "Deutsch"
        case .en: return "English"
        case .ja: return "日本語"
        case .ko: return "한국어"
        case .zhHans: return "简体中文"
        case .zhHant: return "繁體中文"
        case .th: return "ไทย"
        }
    }
    public func locale(system: Locale) -> Locale {
        self == .system ? system : Locale(identifier: rawValue)
    }
}

/// Stable help identifiers, deliberately independent of translated labels and saved data.
public enum InputHelpTopic: String, CaseIterable, Sendable {
    case title, desertOfficial, aid, vip, guildResearch, guildBuilding, sanctumResearch, sanctumBuilding
    case guildTechResearch, guildTechBuilding, lifetimePass, monthlyPass, limudroidSpeed, queue, fieldLab
    case thriftyScience, scholarlyPassion, palmonResearch, costCutter, masterBuilder, buildersPassion, palmonBuilding
    case desertGeneral, sandcraft, prospect, oracle, colossus, barracks, buildCalculus, squad4
    case developmentResearchCost, developmentResearchSpeed, guildDuel, adeptAcademic
    case developmentBuildingCost, developmentBuildingSpeed, masterMason, totalSpeed, flatTime
    case currentResearch, currentBuilding, targetBuilding, currentFate
    public var localizationKey: String { "help." + rawValue }
}
