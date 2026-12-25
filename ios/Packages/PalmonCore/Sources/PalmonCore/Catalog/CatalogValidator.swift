import Foundation

public enum CatalogValidator {
    public static func validate(_ catalog: PalmonCatalog) throws {
        let trees = catalog.technology.trees
        let techs = trees.flatMap(\.techs)
        let buildings = catalog.buildings.buildings
        let fates = catalog.fates.fates
        try require(!trees.isEmpty && !techs.isEmpty && !buildings.isEmpty && !fates.isEmpty, "Empty catalog")
        try unique(trees.map(\.index), "technology tree indices")
        try unique(trees.map(\.id), "technology tree IDs")
        try unique(techs.map(\.id), "technology IDs")
        try unique(techs.flatMap(\.levels).map(\.id), "technology level IDs")
        try unique(buildings.map(\.buildType), "building types")
        try unique(buildings.map(\.id), "building IDs")
        try unique(catalog.buildingInstances.map(\.id), "building instance IDs")
        try unique(fates.map(\.group), "fate group IDs")
        try unique(fates.map(\.name), "fate names (prerequisite lookup)")
        let techLevels = Dictionary(uniqueKeysWithValues: techs.map { ($0.id, Set($0.levels.map(\.level))) })
        let buildingLevels = Dictionary(uniqueKeysWithValues: buildings.map { ($0.id, Set($0.levels.map(\.level))) })
        let fateStages = Dictionary(uniqueKeysWithValues: fates.map { ($0.name, Set($0.levels.map(\.stage))) })

        for tree in trees {
            try require(!tree.id.isEmpty && tree.techs.count == tree.techCount, "Tree ID/count: \(tree.id)")
            try validateBuildings(tree.unlockBuildingsAnyOf, against: buildingLevels)
            for tech in tree.techs {
                try require(!tech.id.isEmpty && !tech.levels.isEmpty && tech.maxLevel == tech.levels.count - 1, "Technology max level: \(tech.id)")
                for (offset, level) in tech.levels.enumerated() {
                    try require(level.level == offset, "Technology level sequence: \(tech.id)")
                    try validateCost(level.cost, time: level.upTimeSeconds, power: level.power, context: tech.id)
                    try require(level.techBuff.rows.allSatisfy { $0.count == 2 } && level.queueBuff.rows.allSatisfy { $0.count == 3 }, "Buff row layout: \(tech.id)")
                    for p in level.prerequisiteTechs {
                        try require(techLevels[p.nameKey]?.contains(p.atLevel) == true, "Unknown technology prerequisite: \(p.nameKey) @ \(p.atLevel)")
                    }
                    try validateBuildings(level.prerequisiteBuildings, against: buildingLevels)
                }
            }
        }

        for building in buildings {
            let levels = building.levels
            try require(!levels.isEmpty && levels.last?.level == Decimal(building.maxLevel), "Building max level: \(building.id)")
            try unique(levels.map(\.levelLabel), "building level labels: \(building.id)")
            var previous: Decimal = .zero
            for level in levels {
                try require(level.level > previous && !level.levelLabel.isEmpty, "Building level sequence: \(building.id)")
                previous = level.level
                try validateCost(level.cost, time: level.upTimeSeconds, power: level.power, context: building.id)
                try validateBuildings(level.prerequisiteBuildings, against: buildingLevels)
            }
        }

        let stages = ["I", "II", "III", "IV", "V", "VI"]
        for fate in fates {
            try require(!fate.name.isEmpty && fate.levels.map(\.stage) == stages && fate.levels.map(\.quality) == Array(1...6), "Fate stage sequence: \(fate.group)")
            try validateFate(fate.requiresFate, against: fateStages)
            for level in fate.levels {
                try require(level.power >= 0, "Negative fate power: \(fate.group)")
                if let cost = level.upgradeCost {
                    try require(!cost.item.isEmpty && cost.count >= 0, "Invalid fate cost: \(fate.group)")
                }
                try validateFate(level.requiresFate, against: fateStages)
            }
        }
    }

    private static func validateCost(_ amounts: ResourceAmounts, time: Int64, power: Int64, context: String) throws {
        try require(time >= 0 && power >= 0 && amounts.allSatisfy { !$0.key.isEmpty && $0.value >= 0 }, "Negative or invalid cost/time/power: \(context)")
    }
    private static func validateBuildings(_ values: [BuildingPrerequisite], against lookup: [String: Set<Decimal>]) throws {
        for p in values {
            try require(lookup[p.nameKey]?.contains(Decimal(p.atLevel)) == true, "Unknown building prerequisite: \(p.nameKey) @ \(p.atLevel)")
        }
    }
    private static func validateFate(_ value: FatePrerequisite?, against lookup: [String: Set<String>]) throws {
        if let value {
            try require(lookup[value.name]?.contains(value.stage) == true, "Unknown fate prerequisite: \(value.name) @ \(value.stage)")
        }
    }
    private static func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
        if !condition() { throw CatalogError.invalid(message) }
    }
    private static func unique<T: Hashable>(_ values: [T], _ context: String) throws {
        try require(Set(values).count == values.count, "Duplicate \(context)")
    }
}
