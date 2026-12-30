import Foundation
import XCTest
@testable import PalmonCore

final class DashboardProgressTests: XCTestCase {
    private func catalog() throws -> PalmonCatalog {
        var url = URL(fileURLWithPath: #filePath)
        for _ in 0..<6 { url.deleteLastPathComponent() }
        return try CatalogLoader.load(directory: url)
    }

    func testResearchEmptyAndCompletedUseAuthoredSteps() throws {
        let c = TechnologyCalculator(catalog: try catalog().technology)
        let empty = try c.evaluate(.init())
        XCTAssertGreaterThan(empty.upgradeProgress.total, 0)
        XCTAssertEqual(empty.upgradeProgress.remaining, empty.upgradeProgress.total)
        XCTAssertEqual(empty.upgradeProgress.fractionCompleted, 0)
        let done = try c.evaluate(.init(levels: c.maximums))
        XCTAssertEqual(done.upgradeProgress.total, empty.upgradeProgress.total)
        XCTAssertEqual(done.upgradeProgress.remaining, 0)
        XCTAssertEqual(done.upgradeProgress.fractionCompleted, 1)
        XCTAssertEqual(done.grand.adjustedTimeSeconds, 0)
        XCTAssertTrue(done.grand.adjustedResources.values.allSatisfy { $0 == 0 })
    }

    func testResearchSquad4ScopeMatchesGrandTotals() throws {
        let c = TechnologyCalculator(catalog: try catalog().technology)
        let tree = try XCTUnwrap(c.catalog.trees.first { $0.label == "Squad 4" })
        let squadSteps = tree.techs.reduce(0) { $0 + $1.maxLevel }
        var state = TechnologyProgress()
        state.modifiers.squad4Active = false
        let excluded = try c.evaluate(state)
        state.modifiers.squad4Active = true
        let included = try c.evaluate(state)
        XCTAssertEqual(included.upgradeProgress.total - excluded.upgradeProgress.total, squadSteps)
        XCTAssertEqual(included.upgradeProgress.remaining - excluded.upgradeProgress.remaining, squadSteps)
        XCTAssertEqual(included.grand.rawTimeSeconds - excluded.grand.rawTimeSeconds, try XCTUnwrap(included.trees[tree.id]).rawTimeSeconds)
    }

    func testResearchProgressDoesNotDependOnBonuses() throws {
        let c = TechnologyCalculator(catalog: try catalog().technology)
        let tech = try XCTUnwrap(c.catalog.trees.filter { $0.label != "Squad 4" }.flatMap(\.techs).first { $0.maxLevel >= 2 })
        var state = TechnologyProgress(levels: [tech.id: 2])
        let first = try c.evaluate(state)
        XCTAssertEqual(first.upgradeProgress.completed, 2)
        state.modifiers.lifetimePass = true
        let boosted = try c.evaluate(state)
        XCTAssertEqual(first.upgradeProgress, boosted.upgradeProgress)
        XCTAssertLessThan(boosted.grand.adjustedTimeSeconds, first.grand.adjustedTimeSeconds)
        XCTAssertEqual(boosted.grand.rawResources, first.grand.rawResources)
    }

    func testBuildingPeakStagesAndTargetsUseExactAuthoredSequence() throws {
        let c = BuildingCalculator(instances: try catalog().buildingInstances)
        let item = try XCTUnwrap(c.instances.first { c.sequence($0).contains(Decimal(string: "30.1")!) })
        let goal = Decimal(string: "30.2")!
        XCTAssertTrue(c.sequence(item).contains(goal))
        let allZero = Dictionary(uniqueKeysWithValues: c.instances.map { ($0.id, Decimal.zero) })
        var state = BuildingProgress(levels: [item.id: 30], targets: allZero)
        state.targets[item.id] = goal
        let snapshot = try c.evaluate(state)
        let planned = item.building.levels.filter { $0.level > 0 && $0.level <= goal }.count
        XCTAssertEqual(snapshot.upgradeProgress.total, planned)
        XCTAssertEqual(snapshot.upgradeProgress.remaining, 2)
        XCTAssertEqual(snapshot.upgradeProgress.remaining, snapshot.grand.stages)
        XCTAssertEqual(snapshot.grand, try XCTUnwrap(snapshot.instances[item.id]))
    }

    func testBuildingNoTargetsAndBelowCurrent() throws {
        let c = BuildingCalculator(instances: try catalog().buildingInstances)
        let allZero = Dictionary(uniqueKeysWithValues: c.instances.map { ($0.id, Decimal.zero) })
        let empty = try c.evaluate(.init(targets: allZero))
        XCTAssertEqual(empty.upgradeProgress.total, 0)
        XCTAssertNil(empty.upgradeProgress.fractionCompleted)
        XCTAssertEqual(empty.grand.stages, 0)
        let item = try XCTUnwrap(c.instances.first { c.maximum($0) >= 5 })
        var state = BuildingProgress(levels: [item.id: 5], targets: allZero)
        state.targets[item.id] = 3
        let reached = try c.evaluate(state)
        XCTAssertEqual(reached.upgradeProgress.total, item.building.levels.filter { $0.level > 0 && $0.level <= 3 }.count)
        XCTAssertEqual(reached.upgradeProgress.remaining, 0)
        XCTAssertEqual(reached.upgradeProgress.fractionCompleted, 1)
    }

    func testBuildingSeparateSlotsAndResearchBonusChanges() throws {
        let c = BuildingCalculator(instances: try catalog().buildingInstances)
        let second = try XCTUnwrap(c.instances.first { $0.slot == 2 && c.maximum($0) >= 5 })
        let first = try XCTUnwrap(c.instances.first { $0.building.id == second.building.id && $0.slot == 1 })
        var targets = Dictionary(uniqueKeysWithValues: c.instances.map { ($0.id, Decimal.zero) })
        targets[first.id] = 5; targets[second.id] = 5
        let state = BuildingProgress(levels: [first.id: 2, second.id: 4], targets: targets)
        let ordinary = try c.evaluate(state)
        let boosted = try c.evaluate(state, technologyLevels: ["tech_name_new_100100_1_title": 5])
        XCTAssertEqual(ordinary.upgradeProgress.remaining, c.upcoming(first, state).count + c.upcoming(second, state).count)
        XCTAssertEqual(ordinary.upgradeProgress, boosted.upgradeProgress)
        XCTAssertLessThan(boosted.grand.adjustedTimeSeconds, ordinary.grand.adjustedTimeSeconds)
        XCTAssertEqual(ordinary.grand.rawResources, boosted.grand.rawResources)
    }

    func testPercentageNeverShowsPrematureCompletion() {
        let nearly = UpgradeProgress(total: 10_000, remaining: 1)
        XCTAssertEqual(nearly.displayFraction, 0.999)
        XCTAssertEqual(UpgradeProgress(total: 10_000, remaining: 0).displayFraction, 1)
        XCTAssertNil(UpgradeProgress(total: 0, remaining: 0).displayFraction)
    }
}
