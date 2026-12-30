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

/// Stable presentation message, separate from Error.localizedDescription and
/// from the selected language. A language change can re-render an existing error.
/// Technical decoder details and filesystem paths are deliberately not displayed.
public struct AppFailure: Equatable, Sendable {
    public let key: String
    public let argument: String?

    public init(key: String, argument: String? = nil) {
        self.key = key
        self.argument = argument
    }

    public func rendered(translate: (String) -> String) -> String {
        let template = translate(key)
        guard let argument else { return template }
        return template.replacingOccurrences(of: "%@", with: argument)
    }

    public static func classify(_ error: Error) -> Self {
        switch error {
        case let e as ProfileError:
            switch e {
            case .invalidLibrary: return .init(key: "error.profileBackup")
            case .invalidName: return .init(key: "error.profileName")
            case .missingProfile: return .init(key: "error.profileMissing")
            case .lastProfile: return .init(key: "error.lastProfile")
            case .incompatibleCatalog(let name): return .init(key: "error.profileCatalog", argument: name)
            case .staleSession: return .init(key: "error.staleSession")
            case .oversizedBackup: return .init(key: "error.fileTooLarge")
            }
        case let e as TechnologyProgressError:
            switch e {
            case .unsupportedVersion(let version): return .init(key: "error.schemaVersion", argument: String(version))
            case .invalidImport: return .init(key: "error.invalidImport")
            case .noKnownLevels: return .init(key: "error.noKnownEntries")
            }
        case let e as TechnologyCalculationError:
            switch e {
            case .overflow: return .init(key: "error.calculation")
            case .invalidModifiers: return .init(key: "error.modifiers")
            }
        case let e as BuildingError:
            switch e {
            case .overflow: return .init(key: "error.calculation")
            case .invalidImport: return .init(key: "error.invalidImport")
            case .unknownKeys: return .init(key: "error.noKnownEntries")
            case .unsupportedVersion: return .init(key: "error.schema")
            }
        case let e as FateCalculationError:
            switch e {
            case .overflow: return .init(key: "error.calculation")
            case .invalidImport: return .init(key: "error.invalidImport")
            case .unknownKeys: return .init(key: "error.noKnownEntries")
            case .unsupportedVersion: return .init(key: "error.schema")
            }
        case let e as CatalogError:
            switch e {
            case .missingFile(let name): return .init(key: "error.catalogMissing", argument: name)
            case .oversizedFile: return .init(key: "error.fileTooLarge")
            case .decoding(let name, _): return .init(key: "error.catalogFile", argument: name)
            case .invalid: return .init(key: "error.catalogInvalid")
            }
        case let e as CatalogUpdateError:
            switch e {
            case .invalidManifest: return .init(key: "error.catalogInvalid")
            case .invalidFile(let file): return .init(key: "error.catalogFile", argument: file)
            case .invalidResponse: return .init(key: "error.network")
            case .oversized: return .init(key: "error.fileTooLarge")
            case .notNewer: return .init(key: "error.catalogNotNewer")
            case .noRollback: return .init(key: "error.noRollback")
            }
        case is DecodingError: return .init(key: "error.invalidImport")
        case is EncodingError: return .init(key: "error.storage")
        case is CocoaError: return .init(key: "error.storage")
        case is URLError: return .init(key: "error.network")
        default: return .init(key: "error.unexpected")
        }
    }
}
