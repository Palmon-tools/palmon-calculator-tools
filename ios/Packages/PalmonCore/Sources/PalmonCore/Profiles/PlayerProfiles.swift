import Foundation

public struct PlayerProfile: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public var name: String
    public var technology: TechnologyProgress
    public var buildings: BuildingProgress
    public var achievements: FateProgress
    public init(id:UUID=UUID(),name:String,technology:TechnologyProgress = .init(),buildings:BuildingProgress = .init(),achievements:FateProgress = .init()) {
        self.id=id; self.name=name; self.technology=technology; self.buildings=buildings;self.achievements=achievements
    }
}
public struct ProfileLibrary: Codable, Equatable, Sendable {
    public let schemaVersion:Int
    public var activeID:UUID
    public var profiles:[PlayerProfile]
    public init(profiles:[PlayerProfile],activeID:UUID) {
        schemaVersion=1;self.profiles=profiles;self.activeID=activeID
    }
    public var active:PlayerProfile? {profiles.first { $0.id==activeID }}
    public func validated()throws->Self {
        guard schemaVersion==1, !profiles.isEmpty, profiles.count<=100,
              Set(profiles.map(\.id)).count==profiles.count,active != nil else {throw ProfileError.invalidLibrary}
        for p in profiles {
            guard !p.name.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty,p.name.count<=80,
                  p.technology.schemaVersion==1,p.buildings.schemaVersion==1,p.achievements.schemaVersion==1 else {throw ProfileError.invalidLibrary}
        }
        return self
    }
    public mutating func create(name:String)throws {
        guard profiles.count<100 else {throw ProfileError.invalidLibrary}
        let cleaned=try Self.cleanName(name)
        let p=PlayerProfile(name:cleaned)
        profiles.append(p);activeID=p.id
        _=try validated()
    }
    public mutating func rename(_ id:UUID,name:String)throws {
        guard let i=profiles.firstIndex(where:{$0.id==id}) else {throw ProfileError.missingProfile}
        profiles[i].name=try Self.cleanName(name)
    }
    public mutating func activate(_ id:UUID)throws {
        guard profiles.contains(where:{$0.id==id}) else {throw ProfileError.missingProfile}
        activeID=id
    }
    public mutating func delete(_ id:UUID)throws {
        guard profiles.count>1 else {throw ProfileError.lastProfile}
        guard profiles.contains(where:{$0.id==id}) else {throw ProfileError.missingProfile}
        profiles.removeAll {$0.id==id}
        if activeID==id { activeID=profiles[0].id }
    }
    public static func cleanName(_ name:String)throws->String {
        let n=name.trimmingCharacters(in:.whitespacesAndNewlines)
        guard !n.isEmpty,n.count<=80 else {throw ProfileError.invalidName}
        return n
    }
    /// Reject a catalog that would silently truncate any profile's saved levels or targets.
    public func verifyCompatibility(with catalog:PalmonCatalog)throws {
        let tc=TechnologyCalculator(catalog:catalog.technology)
        let bc=BuildingCalculator(instances:catalog.buildingInstances)
        let fc=FateCalculator(catalog:catalog.fates)
        for p in profiles {
            guard TechnologyLegacyFormat.sanitize(p.technology.levels,maximums:tc.maximums)==p.technology.levels,
                  bc.normalized(p.buildings).levels==p.buildings.levels,
                  bc.normalized(p.buildings).targets==p.buildings.targets,
                  fc.normalized(p.achievements).stages==p.achievements.stages else {throw ProfileError.incompatibleCatalog(p.name)}
            guard p.technology.modifiers==p.technology.modifiers.normalized(),
                  p.buildings.modifiers==p.buildings.modifiers.normalized() else {throw ProfileError.invalidLibrary}
            _=try tc.evaluate(p.technology)
            _=try bc.evaluate(p.buildings,technologyLevels:p.technology.levels)
            _=try fc.evaluate(p.achievements)
        }
    }
}

public enum ProfileError: LocalizedError {
    case invalidLibrary, invalidName, missingProfile, lastProfile, incompatibleCatalog(String), staleSession, oversizedBackup
    public var errorDescription:String? {
        switch self {
        case .invalidLibrary:return "Invalid or unsupported profile backup"
        case .invalidName:return "Profile name must contain 1–80 characters"
        case .missingProfile:return "Profile not found"
        case .lastProfile:return "The last profile cannot be deleted"
        case .incompatibleCatalog(let n):return "Catalog would change saved progress in profile: \(n)"
        case .staleSession:return "Profile changed; reopen this calculator"
        case .oversizedBackup:return "Profile backup exceeds size limit"
        }
    }
}
public struct ProfileLibraryStore:Sendable {
    public let directory:URL
    public init(directory:URL){self.directory=directory}
    public var fileURL:URL {directory.appendingPathComponent("profiles-v1.json")}
    public static let maxBytes=20*1024*1024
    /// If new storage exists, read it or fail closed, never remigrate over corruption.
    /// Migration is all-or-nothing and leaves the original three files untouched.
    public func loadOrMigrate(defaultName:String,catalog:PalmonCatalog)throws->ProfileLibrary {
        if FileManager.default.fileExists(atPath:fileURL.path) {
            let size=try fileURL.resourceValues(forKeys:[.fileSizeKey]).fileSize ?? 0
            guard size<=Self.maxBytes else {throw ProfileError.oversizedBackup}
            let state=try decodeBackup(Data(contentsOf:fileURL))
            try state.verifyCompatibility(with:catalog)
            return state
        }
        let techURL=directory.appendingPathComponent("technology-progress-v1.json")
        let buildingURL=directory.appendingPathComponent("building-progress-v1.json")
        let fateURL=directory.appendingPathComponent("fate-progress-v1.json")
        for url in [techURL,buildingURL,fateURL] where FileManager.default.fileExists(atPath:url.path) {
            guard (try url.resourceValues(forKeys:[.fileSizeKey]).fileSize ?? 0)<=Self.maxBytes else {throw ProfileError.oversizedBackup}
        }
        let oldTech=try TechnologyProgressStore(fileURL:techURL).load()
        let oldBuildings=try BuildingProgressStore(fileURL:buildingURL).load()
        let oldFates=try FateProgressStore(fileURL:fateURL).load()
        let tc=TechnologyCalculator(catalog:catalog.technology)
        let bc=BuildingCalculator(instances:catalog.buildingInstances)
        let fc=FateCalculator(catalog:catalog.fates)
        // Apply the same filtering and clamping that the previous calculators
        // performed; the untouched legacy files remain available for recovery.
        let profile=try PlayerProfile(name:ProfileLibrary.cleanName(defaultName),
           technology:TechnologyProgress(levels:TechnologyLegacyFormat.sanitize(oldTech.levels,maximums:tc.maximums),modifiers:oldTech.modifiers.normalized()),
           buildings:bc.normalized(oldBuildings),achievements:fc.normalized(oldFates))
        let state=ProfileLibrary(profiles:[profile],activeID:profile.id)
        try state.verifyCompatibility(with:catalog)
        try save(state)
        return state
    }
    public func encodeBackup(_ state:ProfileLibrary)throws->Data {
        _=try state.validated()
        let encoder=JSONEncoder();encoder.outputFormatting=[.sortedKeys,.prettyPrinted]
        let bytes=try encoder.encode(state)
        guard bytes.count<=Self.maxBytes else {throw ProfileError.oversizedBackup}
        return bytes
    }
    public func decodeBackup(_ data:Data)throws->ProfileLibrary {
        guard data.count<=Self.maxBytes else {throw ProfileError.oversizedBackup}
        return try JSONDecoder().decode(ProfileLibrary.self,from:data).validated()
    }
    public func save(_ state:ProfileLibrary)throws {
        let bytes=try encodeBackup(state)
        try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true)
        try bytes.write(to:fileURL,options:.atomic)
    }
    private static let recoveryPrefix = "profiles-before-restore-"
    private static let legacyRecoveryNames: Set<String> = [
        "technology-progress-v1.json", "building-progress-v1.json", "fate-progress-v1.json"
    ]

    /// Match only files produced by this store or its three legacy stores.
    /// Never traverse directories or follow symbolic links during cleanup.
    private func recoveryFiles(includeLegacy: Bool) throws -> [URL] {
        let keys: Set<URLResourceKey> = [.isRegularFileKey, .isSymbolicLinkKey]
        return try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: Array(keys))
            .filter { url in
                let name = url.lastPathComponent
                let isRestore = name.hasPrefix(Self.recoveryPrefix) && name.hasSuffix(".json") &&
                    UUID(uuidString: String(name.dropFirst(Self.recoveryPrefix.count).dropLast(5))) != nil
                guard isRestore || (includeLegacy && Self.legacyRecoveryNames.contains(name)) else { return false }
                let values = try url.resourceValues(forKeys: keys)
                return values.isRegularFile == true && values.isSymbolicLink != true
            }
    }

    /// Keep the previous library before writing the replacement. Prune older
    /// restore copies only after a successful atomic write and a valid previous
    /// library. Failure must not remove any existing recovery material.
    /// Returns false if older copies could not safely be pruned; restore itself
    /// has succeeded in that case, so callers must still adopt the new state.
    @discardableResult
    public func restore(_ state: ProfileLibrary) throws -> Bool {
        try restore(state) { data, url in try data.write(to: url, options: .atomic) }
    }

    // The writer is injectable internally to test failures after copying.
    @discardableResult
    func restore(_ state: ProfileLibrary, write: (Data, URL) throws -> Void) throws -> Bool {
        let data = try encodeBackup(state)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var recovery: URL?
        var previousValid = false
        if FileManager.default.fileExists(atPath: fileURL.path) {
            let values = try fileURL.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey])
            guard values.isRegularFile == true, values.isSymbolicLink != true else { throw ProfileError.invalidLibrary }
            if let size = values.fileSize, size <= Self.maxBytes {
                previousValid = (try? decodeBackup(Data(contentsOf: fileURL))) != nil
            }
            let copy = directory.appendingPathComponent("\(Self.recoveryPrefix)\(UUID().uuidString).json")
            try FileManager.default.copyItem(at: fileURL, to: copy)
            recovery = copy
        }
        try write(data, fileURL)
        guard let recovery else { return true }
        guard previousValid else { return false }
        do {
            for url in try recoveryFiles(includeLegacy: false) where url.lastPathComponent != recovery.lastPathComponent {
                try FileManager.default.removeItem(at: url)
            }
            return true
        } catch {
            // The replacement is already committed. Keep the new recovery copy
            // and let the UI report that old copies may remain.
            return false
        }
    }

    /// Explicit deletion is allowed only with an intact active library.
    /// User exports, unknown files, and the active library are never removed.
    public func clearRecoveryCopies() throws {
        let values = try fileURL.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey])
        guard values.isRegularFile == true, values.isSymbolicLink != true,
              let size = values.fileSize, size <= Self.maxBytes else { throw ProfileError.invalidLibrary }
        _ = try decodeBackup(Data(contentsOf: fileURL))
        for url in try recoveryFiles(includeLegacy: true) {
            try FileManager.default.removeItem(at: url)
        }
    }
}
