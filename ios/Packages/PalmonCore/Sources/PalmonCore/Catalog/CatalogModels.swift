import Foundation

/// Source resource keys are intentionally open-ended. Values can exceed Int32.
public typealias ResourceAmounts = [String: Int64]

public struct CatalogMetadata: Decodable, Sendable {
    public let game: String?
    public let package: String?
    public let version: String?
    public let source: String?
    public let resourceTypeCodes: [String: String]?
    public let notes: [String]?
}

public struct TechnologyCatalog: Decodable, Sendable {
    public let meta: CatalogMetadata
    public let trees: [TechnologyTree]
}

public struct TechnologyTree: Decodable, Identifiable, Sendable {
    public let index: Int
    public let label: String
    public let nameKey: String
    public let displayName: String
    public let imageId: Int
    public let iconSpritePath: String
    public let enterType: Int
    public let unlockBuildingsAnyOf: [BuildingPrerequisite]
    public let prerequisiteTechProgress: [Int]
    public let openDayAfter: Int
    public let seasonRestriction: [Int]
    public let techCount: Int
    public let totalLevels: Int
    public let techs: [Technology]
    public var id: String { nameKey }
}

public struct Technology: Decodable, Identifiable, Sendable {
    public let techType: Int
    public let nameKey: String
    public let displayName: String
    public let iconId: Int
    public let iconSpritePath: String
    public let maxLevel: Int
    public let layers: Int
    public let levels: [TechnologyLevel]
    public var id: String { nameKey }
}

public struct TechnologyLevel: Decodable, Identifiable, Sendable {
    public let id: Int
    public let level: Int
    public let next: Int
    public let power: Int64
    public let cost: ResourceAmounts
    public let upTimeSeconds: Int64
    public let prerequisiteTechs: [TechnologyPrerequisite]
    public let prerequisiteBuildings: [BuildingPrerequisite]
    public let desc1Keys: [String]
    public let desc2Keys: [String]
    public let buffShow: Int
    public let techBuff: SourceBuffRows
    public let queueBuff: SourceBuffRows
}

/// The source represents an empty buff collection as either [] or {}.
/// A nonempty object is deliberately rejected rather than silently discarding data.
public struct SourceBuffRows: Decodable, Sendable {
    public let rows: [[Int]]
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let rows = try? container.decode([[Int]].self) {
            self.rows = rows
        } else if let emptyObject = try? container.decode([String: Int].self), emptyObject.isEmpty {
            self.rows = []
        } else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Expected integer buff rows or an empty object")
        }
    }
}

public struct TechnologyPrerequisite: Decodable, Sendable {
    public let techId: Int
    public let treeLabel: String
    public let treeType: Int
    public let techType: Int
    public let nameKey: String
    public let atLevel: Int
    public let displayName: String
}

public struct BuildingPrerequisite: Decodable, Sendable {
    public let buildingId: Int
    public let buildType: Int
    public let nameKey: String
    public let atLevel: Int
    public let iconSpritePath: String
    public let displayName: String
}

public struct BuildingCatalog: Decodable, Sendable {
    public let meta: CatalogMetadata
    public let buildings: [Building]
}

public struct Building: Decodable, Identifiable, Sendable {
    public let buildType: Int
    public let nameKey: String
    public let displayName: String
    public let iconSpritePath: String
    public let maxLevel: Int
    public let levels: [BuildingLevel]
    public var id: String { nameKey.isEmpty ? "build_type_\(buildType)" : nameKey }
}

public struct BuildingLevel: Decodable, Sendable {
    /// This numeric ID is not unique in the source (normal and peak levels may share it).
    public let id: Int
    public let level: Decimal
    public let levelLabel: String
    public let peakLevel: Int?
    public let power: Int64
    public let cost: ResourceAmounts
    public let upTimeSeconds: Int64
    public let prerequisiteBuildings: [BuildingPrerequisite]
}

public struct BuildingInstance: Identifiable, Sendable {
    public let building: Building
    public let slot: Int
    public var id: String { slot == 1 ? building.id : "\(building.id)#\(slot)" }
    
    /// Unique within the catalog even if numeric source IDs are shared.
    public func levelID(_ level: BuildingLevel) -> String { "\(id):\(level.levelLabel)" }
}

public struct FateCatalog: Decodable, Sendable {
    public let meta: CatalogMetadata
    public let fates: [Fate]
}

public struct Fate: Decodable, Identifiable, Sendable {
    public let group: Int
    public let name: String
    public let rank: Int
    public let openDay: Int
    public let seasonDay: [Int]
    public let baseLevel: Int
    public let hidden: Bool
    public let heroes: [FateHero]
    public let requiresFate: FatePrerequisite?
    public let levels: [FateLevel]
    public var id: Int { group }
}

public struct FateHero: Decodable, Sendable {
    public let id: Int
    public let name: String
    public let evo: Int
}

public struct FatePrerequisite: Decodable, Sendable {
    // Source uses display name rather than group. Resolve against the verified catalog.
    public let name: String
    public let stage: String
}

public struct FateLevel: Decodable, Sendable {
    public let stage: String
    public let quality: Int
    public let power: Int64
    public let requiresFate: FatePrerequisite?
    public let stats: [FateStat]
    public let upgradeCost: FateUpgradeCost?
}

public struct FateStat: Decodable, Sendable {
    public let name: String
    /// The source value is absolute, and for percentages expressed in hundredths of a percent.
    public let value: Int64
    public let pct: Bool
}

public struct FateUpgradeCost: Decodable, Sendable {
    public let item: String
    public let count: Int64
}
