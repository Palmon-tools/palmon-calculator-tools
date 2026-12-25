import Foundation

public struct TechnologyFactors: Codable, Equatable, Sendable {
    public let developmentResourcePct: Double
    public let developmentSpeedPct: Double
    public let guildDuelSpeedPct: Double
    public let adeptAcademicMinutes: Double
    public let speedBonusPct: Double
    public let materialFactor: Double
    public let electricityFactor: Double
    public let timeFactor: Double
    public let flatSeconds: Double

    public func resourceFactor(_ key: String) -> Double {
        if key.hasPrefix("TriumphBadge") { return 1 }
        return key.hasPrefix("Electricity") ? electricityFactor : materialFactor
    }

    /// Web parity: floor after speed adjustment, then subtract flat seconds per level.
    /// A decimal minute input may yield fractional remaining seconds.
    public func adjustedTime(_ raw: Int64) -> Double {
        max(0, floor(Double(raw) * timeFactor) - flatSeconds)
    }
}

public struct TechnologyTotals: Codable, Equatable, Sendable {
    public let rawResources: ResourceAmounts
    public let adjustedResources: ResourceAmounts
    public let rawTimeSeconds: Int64
    public let adjustedTimeSeconds: Double
}

public struct TechnologySnapshot: Sendable {
    public let factors: TechnologyFactors
    public let grand: TechnologyTotals
    public let trees: [String: TechnologyTotals]
    public let technologies: [String: TechnologyTotals]
    public let levels: [String: Int]
    public let upgradeProgress: UpgradeProgress
}

public enum TechnologyCalculationError: LocalizedError {
    case overflow
    case invalidModifiers
    public var errorDescription: String? {
        switch self {
        case .overflow: return "Technology calculation exceeds the supported numeric range."
        case .invalidModifiers: return "Research modifiers exceed the supported numeric range."
        }
    }
}

public struct TechnologyCalculator: Sendable {
    public let catalog: TechnologyCatalog
    public let maximums: [String: Int]

    private static let efficientResearch = "tech_name_new_101200_12_title"
    private static let adeptAcademic = "new_tech_name_000015_name"
    private static let quickMinds = [
        "tech_name_new_100400_4_title", "tech_name_new_101900_19_title",
        "tech_name_new_102600_26_title", "tech_name_new_103300_33_title"
    ]

    public init(catalog: TechnologyCatalog) {
        self.catalog = catalog
        self.maximums = Dictionary(catalog.trees.flatMap(\.techs).map { ($0.id, $0.maxLevel) }, uniquingKeysWith: { first, _ in first })
    }

    public func evaluate(_ state: TechnologyProgress) throws -> TechnologySnapshot {
        let levels = TechnologyLegacyFormat.sanitize(state.levels, maximums: maximums)
        let m = state.modifiers.normalized()
        let factors = try factors(levels: levels, modifiers: m)
        var grand = Raw()
        var trees: [String: TechnologyTotals] = [:]
        var technologies: [String: TechnologyTotals] = [:]
        var plannedStages = 0, remainingStages = 0
        for tree in catalog.trees {
            let included = tree.label != "Squad 4" || m.squad4Active
            var treeTotal = Raw()
            let ordered = tree.techs.sorted { a, b in
                a.layers == b.layers ? a.techType < b.techType : a.layers < b.layers
            }
            for tech in ordered {
                let current = levels[tech.id, default: 0]
                var techTotal = Raw()
                if included { plannedStages += tech.maxLevel }
                for level in tech.levels where level.level > current && level.level != 0 {
                    try techTotal.add(resources: level.cost, rawTime: level.upTimeSeconds, adjustedTime: factors.adjustedTime(level.upTimeSeconds))
                    if included { remainingStages += 1 }
                }
                technologies[tech.id] = try techTotal.result(factors: factors)
                try treeTotal.add(techTotal)
                // Grand totals use the same per-technology accumulation order as the web.
                if included { try grand.add(techTotal) }
            }
            trees[tree.id] = try treeTotal.result(factors: factors)
        }
        return TechnologySnapshot(factors: factors, grand: try grand.result(factors: factors), trees: trees, technologies: technologies, levels: levels, upgradeProgress: .init(total: plannedStages, remaining: remainingStages))
    }

    public func levelBreakdown(_ level: TechnologyLevel, factors: TechnologyFactors) throws -> TechnologyTotals {
        var raw = Raw()
        try raw.add(resources: level.cost, rawTime: level.upTimeSeconds, adjustedTime: factors.adjustedTime(level.upTimeSeconds))
        return try raw.result(factors: factors)
    }

    private func factors(levels: [String: Int], modifiers m: TechnologyModifiers) throws -> TechnologyFactors {
        let devResource = Double(levels[Self.efficientResearch, default: 0]) * 0.5
        let devSpeed = Self.quickMinds.reduce(0.0) { $0 + Double(levels[$1, default: 0]) }
        let guildTree = catalog.trees.first { $0.label == "Guild Duel" }
        let guildMaxed = guildTree.map { tree in
            !tree.techs.isEmpty && tree.techs.allSatisfy { levels[$0.id, default: 0] >= $0.maxLevel }
        } ?? false
        let guildSpeed = guildMaxed ? 10.0 : 0
        let adeptMinutes = Double(levels[Self.adeptAcademic, default: 0]) * 2
        // Preserve the addition order of the JS reference to avoid boundary-rounding changes.
        var speed = devSpeed + guildSpeed
        speed += m.vip; speed += m.title; speed += m.researchAid
        speed += m.lifetimePass ? 30 : 0
        speed += m.researchQueue == 2 ? m.fieldlabSpeedPct2 : m.fieldlabSpeedPct1
        speed += m.limudroidPct; speed += m.guildOfficialPct; speed += m.sanctumPct
        speed += m.allianceTechPct; speed += m.desertOfficialPct
        let flat = (m.limudroidMinuteBonus + m.scholarlyPassionMin + adeptMinutes) * 60
        let material = 1 - (devResource + m.builderClassPct) / 100
        let electricity = 1 - m.builderClassPct / 100
        guard speed.isFinite, flat.isFinite, material >= 0, electricity >= 0 else {
            throw TechnologyCalculationError.invalidModifiers
        }
        return .init(developmentResourcePct: devResource, developmentSpeedPct: devSpeed,
                     guildDuelSpeedPct: guildSpeed, adeptAcademicMinutes: adeptMinutes,
                     speedBonusPct: speed, materialFactor: material, electricityFactor: electricity,
                     timeFactor: 1 / (1 + speed / 100), flatSeconds: flat)
    }

    private struct Raw {
        var resources: ResourceAmounts = [:]
        var time: Int64 = 0
        var adjusted: Double = 0

        mutating func add(resources new: ResourceAmounts, rawTime: Int64, adjustedTime: Double) throws {
            for (key, value) in new {
                let (sum, overflow) = resources[key, default: 0].addingReportingOverflow(value)
                guard !overflow else { throw TechnologyCalculationError.overflow }
                resources[key] = sum
            }
            let (sum, overflow) = time.addingReportingOverflow(rawTime)
            guard !overflow, (adjusted + adjustedTime).isFinite else { throw TechnologyCalculationError.overflow }
            time = sum
            adjusted += adjustedTime
        }

        mutating func add(_ other: Raw) throws {
            try add(resources: other.resources, rawTime: other.time, adjustedTime: other.adjusted)
        }

        func result(factors: TechnologyFactors) throws -> TechnologyTotals {
            var net: ResourceAmounts = [:]
            for (key, value) in resources {
                // Tech rounds the aggregate, unlike Buildings' per-level ceil.
                let amount = Double(value) * factors.resourceFactor(key)
                guard let rounded = Int64(exactly: amount.rounded(.toNearestOrAwayFromZero)) else {
                    throw TechnologyCalculationError.overflow
                }
                net[key] = rounded
            }
            return .init(rawResources: resources, adjustedResources: net, rawTimeSeconds: time, adjustedTimeSeconds: adjusted)
        }
    }
}
