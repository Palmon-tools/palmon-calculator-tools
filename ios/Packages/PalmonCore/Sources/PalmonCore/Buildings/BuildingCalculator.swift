import Foundation
import CoreFoundation

public struct BuildingModifiers: Codable, Equatable, Sendable {
    public var title: Double = 0
    public var constructionAid: Double = 0
    public var vip: Double = 0
    public var lifetimePass = false
    public var monthlyPass = false
    public var builderClassPct: Double = 0
    public var masterBuilderPct: Double = 0
    public var builderPassionMin: Double = 0
    public var palmonBuildMin: Double = 0
    public var guildOfficialPct: Double = 0
    public var sanctumPct: Double = 0
    public var allianceTechPct: Double = 0
    public var desertAdvEng: Double = 0
    public var desertAdvEng2: Double = 0
    public var desertAdvEng3: Double = 0
    public var desertExpansion: Double = 0
    public var desertExpansion2: Double = 0
    public var desertExpansion3: Double = 0
    public var desertSandcraft: Double = 0
    public var desertProspect: Double = 0
    public var desertOracle: Double = 0
    public var desertColossus: Double = 0
    public var desertBarracks: Double = 0
    public var desertCalculus: Double = 0
    public init() {}

    public func normalized() -> Self {
        var m = self
        let limits: [(WritableKeyPath<Self, Double>, Double)] = [
            (\.title,60),(\.constructionAid,20),(\.vip,50),(\.builderClassPct,5),
            (\.masterBuilderPct,25),(\.builderPassionMin,180),(\.palmonBuildMin,100_000_000),
            (\.guildOfficialPct,2),(\.sanctumPct,22),(\.allianceTechPct,10),
            (\.desertAdvEng,5),(\.desertAdvEng2,5),(\.desertAdvEng3,5),
            (\.desertExpansion,5),(\.desertExpansion2,5),(\.desertExpansion3,5),
            (\.desertSandcraft,5),(\.desertProspect,5),(\.desertOracle,5),
            (\.desertColossus,5),(\.desertBarracks,5),(\.desertCalculus,2.5)
        ]
        for (key, limit) in limits {
            let v = m[keyPath:key]
            m[keyPath:key] = v.isFinite ? min(limit,max(0,v)) : 0
        }
        return m
    }
    public var desertGeneral: Double {
        desertAdvEng + desertAdvEng2 + desertAdvEng3 + desertExpansion + desertExpansion2 + desertExpansion3
    }
    public func desertSpeed(_ type: Int) -> Double {
        let specific = [71:desertSandcraft,72:desertProspect,73:desertOracle,74:desertColossus,75:desertBarracks]
        return specific[type].map { $0 + desertGeneral } ?? 0
    }
}

public struct BuildingProgress: Codable, Equatable, Sendable {
    public let schemaVersion: Int
    public var levels: [String: Decimal]
    public var targets: [String: Decimal]
    public var modifiers: BuildingModifiers
    public init(levels: [String: Decimal] = [:], targets: [String: Decimal] = [:], modifiers: BuildingModifiers = .init()) {
        schemaVersion = 1; self.levels = levels; self.targets = targets; self.modifiers = modifiers
    }
}

public struct BuildingFactors: Codable, Equatable, Sendable {
    public let developmentResourcePct: Double
    public let developmentSpeedPct: Double
    public let masterMasonMinutes: Double
    public let speedBonusPct: Double
    public let materialFactor: Double
    public let coinFactor: Double
    public let flatSeconds: Double
}

public struct BuildingTotals: Codable, Equatable, Sendable {
    public var rawResources: ResourceAmounts = [:]
    public var adjustedResources: ResourceAmounts = [:]
    public var rawTimeSeconds: Int64 = 0
    public var adjustedTimeSeconds: Int64 = 0
    public var stages: Int = 0
    public init() {}
    fileprivate mutating func add(_ rhs: Self) throws {
        func sum(_ a: Int64, _ b: Int64) throws -> Int64 {
            let (n, overflow) = a.addingReportingOverflow(b)
            guard !overflow else { throw BuildingError.overflow }
            return n
        }
        for (k,v) in rhs.rawResources { rawResources[k] = try sum(rawResources[k, default: 0], v) }
        for (k,v) in rhs.adjustedResources { adjustedResources[k] = try sum(adjustedResources[k, default: 0], v) }
        rawTimeSeconds = try sum(rawTimeSeconds,rhs.rawTimeSeconds)
        adjustedTimeSeconds = try sum(adjustedTimeSeconds,rhs.adjustedTimeSeconds)
        stages += rhs.stages
    }
}

public struct BuildingSnapshot: Sendable {
    public let grand: BuildingTotals
    public let instances: [String: BuildingTotals]
    public let factors: BuildingFactors
    public let reachedTargets: Int
    public let upgradeProgress: UpgradeProgress
}

public enum BuildingError: LocalizedError {
    case overflow, invalidImport, unknownKeys, unsupportedVersion
    public var errorDescription: String? {
        switch self {
        case .overflow: return "Building calculation overflow"
        case .invalidImport: return "Invalid building JSON file"
        case .unknownKeys: return "No known building levels or targets found"
        case .unsupportedVersion: return "Unsupported building progress schema"
        }
    }
}

public struct BuildingCalculator: Sendable {
    public let instances: [BuildingInstance]
    public init(instances: [BuildingInstance]) { self.instances = instances }
    public func sequence(_ item: BuildingInstance) -> [Decimal] {
        Array(Set([Decimal(0)] + item.building.levels.map(\.level))).sorted()
    }
    public func snap(_ value: Decimal, for item: BuildingInstance) -> Decimal {
        guard !value.isNaN, value > 0 else { return 0 }
        return sequence(item).last(where: { $0 <= value + Decimal(string:"0.000000001")! }) ?? 0
    }
    public func maximum(_ item: BuildingInstance) -> Decimal { sequence(item).last ?? 0 }
    public func current(_ item: BuildingInstance, _ state: BuildingProgress) -> Decimal { snap(state.levels[item.id] ?? 0, for:item) }
    public func target(_ item: BuildingInstance, _ state: BuildingProgress) -> Decimal {
        snap(state.targets[item.id] ?? Decimal(min(35,item.building.maxLevel)), for:item)
    }
    public func normalized(_ state: BuildingProgress) -> BuildingProgress {
        let byKey = Dictionary(uniqueKeysWithValues: instances.map { ($0.id,$0) })
        func clean(_ values: [String:Decimal]) -> [String:Decimal] {
            values.reduce(into: [:]) { result, pair in
                if let item = byKey[pair.key] { result[pair.key] = snap(pair.value,for:item) }
            }
        }
        return BuildingProgress(levels:clean(state.levels),targets:clean(state.targets),modifiers:state.modifiers.normalized())
    }
    public func factors(_ modifiers: BuildingModifiers, technologyLevels: [String:Int]) -> BuildingFactors {
        let m = modifiers.normalized()
        func level(_ key: String) -> Double { Double(min(5,max(0,technologyLevels[key,default:0]))) }
        let resource = level("tech_name_new_100900_9_title") * 0.5
        let speed = ["tech_name_new_100100_1_title","tech_name_new_101600_16_title","tech_name_new_102300_23_title","tech_name_new_103000_30_title"].map(level).reduce(0,+)
        let mason = level("new_tech_name_000014_name") * 2
        var bonus = speed + m.title + m.constructionAid + m.vip
        bonus += m.lifetimePass ? 30 : 0
        bonus += m.monthlyPass ? 10 : 0
        bonus += m.guildOfficialPct
        bonus += m.sanctumPct
        bonus += m.allianceTechPct
        bonus += m.masterBuilderPct
        return BuildingFactors(developmentResourcePct:resource,developmentSpeedPct:speed,masterMasonMinutes:mason,
            speedBonusPct:bonus,materialFactor:1 - ((resource + m.builderClassPct)*100).rounded()/10000,
            coinFactor:1 - (m.desertCalculus*100).rounded()/10000,flatSeconds:((m.builderPassionMin + m.palmonBuildMin + mason)*60).rounded())
    }
    public func upcoming(_ item: BuildingInstance, _ state: BuildingProgress) -> [BuildingLevel] {
        let cur = current(item,state), goal = target(item,state)
        return item.building.levels.filter { $0.level > cur && $0.level <= goal && $0.level != 0 }
    }
    public func levelBreakdown(_ level: BuildingLevel, type: Int, modifiers: BuildingModifiers, factors: BuildingFactors) throws -> BuildingTotals {
        func integer(_ value: Double) throws -> Int64 {
            guard value.isFinite, value >= 0, value < Double(Int64.max) else { throw BuildingError.overflow }
            return Int64(value)
        }
        var totals = BuildingTotals()
        totals.rawResources = level.cost
        for (k,v) in level.cost {
            let factor = k.hasPrefix("Gold") || k.hasPrefix("Lumber") || k.hasPrefix("Steel") ? factors.materialFactor : k == "resource_42" ? factors.coinFactor : 1
            if factor == 1 { totals.adjustedResources[k] = v }
            else { totals.adjustedResources[k] = try integer(ceil(Double(v)*factor)) }
        }
        totals.rawTimeSeconds = level.upTimeSeconds
        let speed = factors.speedBonusPct + modifiers.desertSpeed(type)
        let tf = 1 / (1 + speed/100)
        totals.adjustedTimeSeconds = try integer(max(0,floor(Double(level.upTimeSeconds)*tf)-factors.flatSeconds))
        totals.stages = 1
        return totals
    }
    public func evaluate(_ state: BuildingProgress, technologyLevels: [String:Int] = [:]) throws -> BuildingSnapshot {
        let p = normalized(state), f = factors(p.modifiers,technologyLevels:technologyLevels)
        var grand = BuildingTotals(), result: [String:BuildingTotals] = [:], done = 0, plannedStages = 0
        for item in instances {
            var subtotal = BuildingTotals()
            let goal = target(item,p)
            plannedStages += item.building.levels.filter { $0.level > 0 && $0.level <= goal }.count
            if current(item,p) >= goal { done += 1 }
            for level in upcoming(item,p) {
                try subtotal.add(levelBreakdown(level,type:item.building.buildType,modifiers:p.modifiers,factors:f))
            }
            result[item.id] = subtotal; try grand.add(subtotal)
        }
        return BuildingSnapshot(grand:grand,instances:result,factors:f,reachedTargets:done,upgradeProgress:.init(total:plannedStages,remaining:grand.stages))
    }
}

public struct BuildingProgressStore: Sendable {
    public let fileURL: URL
    public init(fileURL: URL) { self.fileURL=fileURL }
    public func load() throws -> BuildingProgress {
        guard FileManager.default.fileExists(atPath:fileURL.path) else { return .init() }
        let state = try JSONDecoder().decode(BuildingProgress.self,from:Data(contentsOf:fileURL))
        guard state.schemaVersion == 1 else { throw BuildingError.unsupportedVersion }
        return state
    }
    public func save(_ state: BuildingProgress) throws {
        guard state.schemaVersion == 1 else { throw BuildingError.unsupportedVersion }
        try FileManager.default.createDirectory(at:fileURL.deletingLastPathComponent(),withIntermediateDirectories:true)
        let e = JSONEncoder(); e.outputFormatting = [.sortedKeys,.prettyPrinted]
        try e.encode(state).write(to:fileURL,options:.atomic)
    }
}

public enum BuildingLegacyFormat {
    public static func importProgress(_ data: Data, calculator: BuildingCalculator, modifiers: BuildingModifiers = .init()) throws -> BuildingProgress {
        guard data.count <= 5*1024*1024,
              let raw = try? JSONSerialization.jsonObject(with:data), let object=raw as? [String:Any] else { throw BuildingError.invalidImport }
        func read(_ o: [String:Any]) -> [String:Decimal] {
            var result: [String:Decimal] = [:]
            for item in calculator.instances {
                guard let value=o[item.id] else { continue }
                let s: String
                if let n=value as? NSNumber, CFGetTypeID(n) != CFBooleanGetTypeID() { s=n.stringValue }
                else if let str=value as? String { s=str }
                else { result[item.id]=0; continue }
                let trimmed=s.trimmingCharacters(in:.whitespacesAndNewlines)
                let prefix=trimmed.range(of:"^[+-]?(?:[0-9]+(?:\\.[0-9]*)?|\\.[0-9]+)(?:[eE][+-]?[0-9]+)?",options:.regularExpression).map { String(trimmed[$0]) }
                result[item.id]=calculator.snap(prefix.flatMap { Decimal(string:$0,locale:Locale(identifier:"en_US_POSIX")) } ?? 0,for:item)
            }
            return result
        }
        let levels=read(object), targets=read(object["_targets"] as? [String:Any] ?? [:])
        guard !levels.isEmpty || !targets.isEmpty || object.isEmpty else { throw BuildingError.unknownKeys }
        return .init(levels:levels,targets:targets,modifiers:modifiers)
    }
    public static func exportProgress(_ state: BuildingProgress, calculator: BuildingCalculator) throws -> Data {
        let p=calculator.normalized(state)
        var object:[String:Any]=p.levels.mapValues { NSDecimalNumber(decimal:$0) }
        object["_targets"]=p.targets.mapValues { NSDecimalNumber(decimal:$0) }
        return try JSONSerialization.data(withJSONObject:object,options:[.sortedKeys,.prettyPrinted])
    }
}
