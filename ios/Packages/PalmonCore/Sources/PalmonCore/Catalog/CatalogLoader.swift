import Foundation

public struct CatalogSummary: Equatable, Sendable {
    public let technologyTreeCount: Int
    public let technologyCount: Int
    public let technologyLevelCount: Int
    public let buildingTypeCount: Int
    public let enabledBuildingTypeCount: Int
    public let buildingInstanceCount: Int
    public let buildingLevelCount: Int
    public let fateCount: Int
    public let visibleFateCount: Int
    public let technologyVersion: String?
    public let buildingVersion: String?
    public let fateSource: String?
}

public struct PalmonCatalog: Sendable {
    public let technology: TechnologyCatalog
    public let buildings: BuildingCatalog
    public let fates: FateCatalog

    /// Retain the entire input; the calculator projection mirrors the verified web generator.
    private static let excludedBuildings: Set<String> = [
        "Generator", "Brick Kiln", "Super Brick Kiln", "Holy Tower",
        "Mithril Workshop", "Super Mithril Workshop", "Storehouse", "Guild Hall"
    ]
    private static let slotCounts: [Int: Int] = [
        3: 4, 8: 7, 9: 4, 12: 4, 13: 4, 14: 4, 58: 4, 59: 4, 69: 4
    ]

    public var enabledBuildings: [Building] {
        buildings.buildings.filter { !Self.excludedBuildings.contains($0.displayName) }
    }
    public var buildingInstances: [BuildingInstance] {
        enabledBuildings.flatMap { building in
            (1...(Self.slotCounts[building.buildType] ?? 1)).map { BuildingInstance(building: building, slot: $0) }
        }
    }

    public var summary: CatalogSummary {
        let techs = technology.trees.flatMap(\.techs)
        return CatalogSummary(
            technologyTreeCount: technology.trees.count,
            technologyCount: techs.count,
            technologyLevelCount: techs.reduce(0) { $0 + $1.levels.count },
            buildingTypeCount: buildings.buildings.count,
            enabledBuildingTypeCount: enabledBuildings.count,
            buildingInstanceCount: buildingInstances.count,
            buildingLevelCount: buildings.buildings.reduce(0) { $0 + $1.levels.count },
            fateCount: fates.fates.count,
            visibleFateCount: fates.fates.filter { !$0.hidden }.count,
            technologyVersion: technology.meta.version,
            buildingVersion: buildings.meta.version,
            fateSource: fates.meta.source
        )
    }
}

public enum CatalogError: LocalizedError, Sendable {
    case missingFile(String)
    case oversizedFile(String)
    case decoding(String, String)
    case invalid(String)

    public var errorDescription: String? {
        switch self {
        case .missingFile(let name): return "Missing catalog: \(name)"
        case .oversizedFile(let name): return "Catalog exceeds size limit: \(name)"
        case .decoding(let name, let reason): return "Invalid catalog \(name): \(reason)"
        case .invalid(let reason): return "Catalog validation failed: \(reason)"
        }
    }
}

public enum CatalogLoader {
    public static let filenames = ["techtrees_final.json", "buildings_final.json", "fates_final.json"]
    private static let maxFileSize = 25 * 1024 * 1024

    /// No network calls. Load an entire validated set before returning it to consumers.
    public static func load(directory: URL) throws -> PalmonCatalog {
        let tech = try decode(TechnologyCatalog.self, directory: directory, file: filenames[0])
        let buildings = try decode(BuildingCatalog.self, directory: directory, file: filenames[1])
        let fates = try decode(FateCatalog.self, directory: directory, file: filenames[2])
        let catalog = PalmonCatalog(technology: tech, buildings: buildings, fates: fates)
        try CatalogValidator.validate(catalog)
        return catalog
    }

    private static func decode<T: Decodable>(_ type: T.Type, directory: URL, file: String) throws -> T {
        let url = directory.appendingPathComponent(file)
        guard FileManager.default.fileExists(atPath: url.path) else { throw CatalogError.missingFile(file) }
        do {
            let resource = try url.resourceValues(forKeys: [.fileSizeKey])
            if let bytes = resource.fileSize, bytes > maxFileSize { throw CatalogError.oversizedFile(file) }
            let data = try Data(contentsOf: url)
            guard data.count <= maxFileSize else { throw CatalogError.oversizedFile(file) }
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            return try decoder.decode(type, from: data)
        } catch let error as CatalogError {
            throw error
        } catch {
            throw CatalogError.decoding(file, String(describing: error))
        }
    }
}
