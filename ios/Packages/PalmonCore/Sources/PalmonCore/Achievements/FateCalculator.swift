import Foundation
import CoreFoundation

public struct FateProgress: Codable, Equatable, Sendable {
    public let schemaVersion: Int
    public var stages: [String:Int]
    public init(stages: [String:Int] = [:]) { schemaVersion = 1; self.stages = stages }
}
public struct FateResult: Codable, Equatable, Sendable {
    public let stage: Int
    public let remaining: ResourceAmounts
    public let stats: ResourceAmounts
    public let power: Int64
}
public struct FateTotals: Codable, Equatable, Sendable {
    public let count: Int
    public let active: Int
    public let maxed: Int
    public let remaining: ResourceAmounts
    public let stats: ResourceAmounts
    public let power: Int64
}
public struct FateSnapshot: Sendable {
    public let totals: FateTotals
    public let fates: [String:FateResult]
}

public enum FateCalculationError: LocalizedError {
    case overflow, invalidImport, unknownKeys, unsupportedVersion
    public var errorDescription: String? {
        switch self {
        case .overflow: return "Achievement calculation overflow"
        case .invalidImport: return "Invalid achievement JSON file"
        case .unknownKeys: return "No known achievement stages found"
        case .unsupportedVersion: return "Unsupported achievement progress schema"
        }
    }
}

public struct FateCalculator: Sendable {
    public let fates: [Fate]
    public init(catalog: FateCatalog) {
        fates = catalog.fates.sorted { $0.rank == $1.rank ? $0.group < $1.group : $0.rank < $1.rank }
    }
    public static let roman = ["0","I","II","III","IV","V","VI"]
    public func stage(_ fate:Fate, _ progress:FateProgress) -> Int {
        min(6,max(0,progress.stages[String(fate.group),default:0]))
    }
    public func normalized(_ progress:FateProgress) -> FateProgress {
        let keys=Set(fates.map { String($0.group) })
        return .init(stages:progress.stages.reduce(into:[:]) { result, pair in
            if keys.contains(pair.key) { result[pair.key]=min(6,max(0,pair.value)) }
        })
    }
    public func currentLevel(_ fate:Fate, _ progress:FateProgress) -> FateLevel? {
        let st=stage(fate,progress)
        return fate.levels.first { $0.quality == st }
    }
    // A row's cost is the cost FROM that row's stage to the next, not to that row.
    // 0 -> I is free; the preconditions are informational, like the website.
    public func nextCost(_ fate:Fate,_ progress:FateProgress)->FateUpgradeCost? {
        let st=stage(fate,progress)
        guard st>0 && st<6 else { return nil }
        return currentLevel(fate,progress)?.upgradeCost
    }
    public func prerequisiteMet(_ requirement:FatePrerequisite, _ progress:FateProgress)->Bool {
        guard let required=fates.first(where: {$0.name == requirement.name}),
              let target=Self.roman.firstIndex(of:requirement.stage) else { return false }
        return stage(required,progress)>=target
    }
    public func filtered(_ progress:FateProgress, showHidden:Bool, hideDone:Bool, query:String)->[Fate] {
        let q=query.trimmingCharacters(in:.whitespacesAndNewlines).lowercased()
        return fates.filter { f in
            (showHidden || !f.hidden) && (!hideDone || stage(f,progress)<6) &&
            (q.isEmpty || f.name.lowercased().contains(q) ||
             f.heroes.contains(where: { $0.name.lowercased().contains(q) }) ||
             (f.levels.first?.stats.contains(where: { $0.name.lowercased().contains(q) }) ?? false))
        }
    }
    private func checkedSum(_ a:Int64,_ b:Int64)throws->Int64 {
        let (value,overflow)=a.addingReportingOverflow(b)
        guard !overflow else { throw FateCalculationError.overflow }
        return value
    }
    private func merge(_ source:ResourceAmounts, into target:inout ResourceAmounts)throws {
        for (k,v) in source { target[k]=try checkedSum(target[k,default:0],v) }
    }
    public func result(_ fate:Fate, progress:FateProgress)throws->FateResult {
        let st=stage(fate,progress)
        var remaining:ResourceAmounts=[:], stats:ResourceAmounts=[:]
        for level in fate.levels where level.quality>=max(st,1) {
            if let cost=level.upgradeCost {
                remaining[cost.item]=try checkedSum(remaining[cost.item,default:0],cost.count)
            }
        }
        let current=currentLevel(fate,progress)
        // Each stage holds absolute bonuses. Percent basis points and flat stats
        // sharing the same name must stay separate, exactly like the JS '|%' key.
        for stat in current?.stats ?? [] {
            let k=stat.name+(stat.pct ? "|%" : "")
            stats[k]=try checkedSum(stats[k,default:0],stat.value)
        }
        return FateResult(stage:st,remaining:remaining,stats:stats,power:current?.power ?? 0)
    }
    public func evaluate(_ progress:FateProgress, showHidden:Bool=false)throws->FateSnapshot {
        var perFate:[String:FateResult]=[:], remaining:ResourceAmounts=[:], stats:ResourceAmounts=[:]
        var power:Int64=0, active=0, maxed=0, count=0
        for fate in fates {
            let r=try result(fate,progress:progress)
            perFate[String(fate.group)]=r
            if !showHidden && fate.hidden { continue }
            count += 1
            if r.stage>0 { active += 1 }
            if r.stage==6 { maxed += 1 }
            power=try checkedSum(power,r.power)
            try merge(r.remaining,into:&remaining); try merge(r.stats,into:&stats)
        }
        return FateSnapshot(totals:.init(count:count,active:active,maxed:maxed,remaining:remaining,stats:stats,power:power),fates:perFate)
    }
}

public struct FateProgressStore: Sendable {
    public let fileURL:URL
    public init(fileURL:URL) { self.fileURL=fileURL }
    public func load()throws->FateProgress {
        guard FileManager.default.fileExists(atPath:fileURL.path) else { return .init() }
        let state=try JSONDecoder().decode(FateProgress.self,from:Data(contentsOf:fileURL))
        guard state.schemaVersion==1 else { throw FateCalculationError.unsupportedVersion }
        return state
    }
    public func save(_ state:FateProgress)throws {
        guard state.schemaVersion==1 else { throw FateCalculationError.unsupportedVersion }
        try FileManager.default.createDirectory(at:fileURL.deletingLastPathComponent(),withIntermediateDirectories:true)
        let e=JSONEncoder();e.outputFormatting=[.sortedKeys,.prettyPrinted]
        try e.encode(state).write(to:fileURL,options:.atomic)
    }
}

// Web's localStorage shape (group ID -> stage), with an explicit user-operated
// file import/export in the app. No account or automatic browser access.
public enum FateLegacyFormat {
    public static func importStages(_ data:Data,calculator:FateCalculator)throws->FateProgress {
        guard data.count<=5*1024*1024,
              let obj=try? JSONSerialization.jsonObject(with:data),let values=obj as? [String:Any] else { throw FateCalculationError.invalidImport }
        let keys=Set(calculator.fates.map { String($0.group) })
        var stages:[String:Int]=[:]
        for (k,v) in values where keys.contains(k) {
            let str:String
            if let n=v as? NSNumber, CFGetTypeID(n) != CFBooleanGetTypeID() { str=n.stringValue }
            else if let s=v as? String { str=s }
            else { stages[k]=0;continue }
            let t=str.trimmingCharacters(in:.whitespacesAndNewlines)
            let prefix=t.range(of:"^[+-]?[0-9]+",options:.regularExpression).map { String(t[$0]) }
            // Clamp long numeric strings without overflowing.
            if let p=prefix {
                stages[k]=min(6,max(0,Int(p) ?? (p.hasPrefix("-") ? 0 : 6)))
            } else { stages[k]=0 }
        }
        guard !stages.isEmpty || values.isEmpty else { throw FateCalculationError.unknownKeys }
        return .init(stages:stages)
    }
    public static func exportStages(_ state:FateProgress,calculator:FateCalculator)throws->Data {
        let e=JSONEncoder();e.outputFormatting=[.sortedKeys,.prettyPrinted]
        return try e.encode(calculator.normalized(state).stages)
    }
}
