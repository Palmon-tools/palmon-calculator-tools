import Foundation
import XCTest
@testable import PalmonCore

final class TechnologyCalculatorTests: XCTestCase {
    private struct FixtureSet: Decodable {
        let sourceCommit: String
        let cases: [Fixture]
    }
    private struct Fixture: Decodable {
        let name: String
        let allMaxed: Bool
        let levels: [String: Int]
        let modifiers: TechnologyModifiers
        let grand: TechnologyTotals
        let trees: [String: TechnologyTotals]
        let factors: TechnologyFactors
    }
    private func calculator() throws -> TechnologyCalculator {
        var url = URL(fileURLWithPath: #filePath)
        for _ in 0..<6 { url.deleteLastPathComponent() }
        return try TechnologyCalculator(catalog: CatalogLoader.load(directory: url).technology)
    }

    private func assertTotals(_ actual: TechnologyTotals, _ expected: TechnologyTotals, _ context: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(actual.rawResources, expected.rawResources, context, file: file, line: line)
        XCTAssertEqual(actual.adjustedResources, expected.adjustedResources, context, file: file, line: line)
        XCTAssertEqual(actual.rawTimeSeconds, expected.rawTimeSeconds, context, file: file, line: line)
        XCTAssertEqual(actual.adjustedTimeSeconds, expected.adjustedTimeSeconds, accuracy: 0.0001, context, file: file, line: line)
    }

    func testSixWebGoldenScenariosIncludingAllTreeSubtotals() throws {
        let calc = try calculator()
        let url = try XCTUnwrap(Bundle.module.url(forResource: "technology_reference", withExtension: "json"))
        let fixtures = try JSONDecoder().decode(FixtureSet.self, from: Data(contentsOf: url))
        XCTAssertEqual(fixtures.sourceCommit, "9f5875bd8f99fe1b595d5944b5989d973241b4f3")
        XCTAssertEqual(fixtures.cases.count, 6)
        for f in fixtures.cases {
            let state = TechnologyProgress(levels: f.allMaxed ? calc.maximums : f.levels, modifiers: f.modifiers)
            let result = try calc.evaluate(state)
            assertTotals(result.grand, f.grand, f.name)
            XCTAssertEqual(result.factors.speedBonusPct, f.factors.speedBonusPct, accuracy: 0.00000001, f.name)
            XCTAssertEqual(result.factors.flatSeconds, f.factors.flatSeconds, accuracy: 0.00000001, f.name)
            XCTAssertEqual(result.factors.materialFactor, f.factors.materialFactor, accuracy: 0.00000001, f.name)
            XCTAssertEqual(result.factors.electricityFactor, f.factors.electricityFactor, accuracy: 0.00000001, f.name)
            XCTAssertEqual(result.factors.timeFactor, f.factors.timeFactor, accuracy: 0.00000001, f.name)
            XCTAssertEqual(result.trees.count, f.trees.count, f.name)
            for tree in calc.catalog.trees {
                let actual = try XCTUnwrap(result.trees[tree.id])
                let expected = try XCTUnwrap(f.trees[tree.label])
                assertTotals(actual, expected, "\(f.name): \(tree.label)")
            }
        }
    }

    func testSquad4OptInAffectsGrandNotTree() throws {
        let calc = try calculator()
        let off = try calc.evaluate(.init())
        var modifier = TechnologyModifiers()
        modifier.squad4Active = true
        let on = try calc.evaluate(.init(modifiers: modifier))
        let squad = try XCTUnwrap(calc.catalog.trees.first { $0.label == "Squad 4" })
        let subtotal = try XCTUnwrap(off.trees[squad.id])
        XCTAssertEqual(on.trees[squad.id], subtotal)
        XCTAssertEqual(on.grand.rawTimeSeconds - off.grand.rawTimeSeconds, subtotal.rawTimeSeconds)
    }

    func testMaxedTechnologyHasNoRemainingCosts() throws {
        let calc = try calculator()
        let tech = try XCTUnwrap(calc.catalog.trees.first?.techs.first)
        let result = try calc.evaluate(.init(levels: [tech.id: tech.maxLevel]))
        let totals = try XCTUnwrap(result.technologies[tech.id])
        XCTAssertTrue(totals.rawResources.isEmpty)
        XCTAssertEqual(totals.adjustedTimeSeconds, 0)
    }

    func testLegacyImportClampsDropsUnknownAndSupportsDecimalPrefix() throws {
        let maxes = ["a": 5, "b": 10, "c": 2, "d": 3]
        let input = Data("{\"a\":999999999999,\"b\":\"  +3junk\",\"c\":-1,\"d\":true,\"unknown\":1}".utf8)
        let values = try TechnologyLegacyFormat.importLevels(input, maximums: maxes)
        XCTAssertEqual(values, ["a": 5, "b": 3, "c": 0])
        let exported = try TechnologyLegacyFormat.exportLevels(values, maximums: maxes)
        XCTAssertEqual(try TechnologyLegacyFormat.importLevels(exported, maximums: maxes), values)
    }

    func testImportRejectsInvalidOrEntirelyUnknownAndAllowsEmpty() throws {
        let maxes = ["known": 5]
        for data in ["[]", "null", "{\"unknown\":2}", "{\"known\":false}"] {
            XCTAssertThrowsError(try TechnologyLegacyFormat.importLevels(Data(data.utf8), maximums: maxes))
        }
        XCTAssertEqual(try TechnologyLegacyFormat.importLevels(Data("{}".utf8), maximums: maxes), [:])
    }

    func testLocalProgressRoundTripAndMissingFile() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = TechnologyProgressStore(fileURL: folder.appendingPathComponent("tech.json"))
        XCTAssertEqual(try store.load(), .init())
        var state = TechnologyProgress(levels: ["tech-id": 2])
        state.modifiers.researchQueue = 2
        state.modifiers.fieldlabSpeedPct2 = 23.45
        try store.save(state)
        XCTAssertEqual(try store.load(), state)
        state.levels = [:]
        try store.save(state)
        XCTAssertEqual(try store.load(), state)
    }

    func testCorruptLocalProgressIsNotReplacedByLoad() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appendingPathComponent("tech.json")
        let bytes = Data("invalid file".utf8)
        try bytes.write(to: file)
        let store = TechnologyProgressStore(fileURL: file)
        XCTAssertThrowsError(try store.load())
        XCTAssertEqual(try Data(contentsOf: file), bytes)
    }
}
