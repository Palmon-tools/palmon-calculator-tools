import Foundation
import XCTest
@testable import PalmonCore

final class CatalogLoaderTests: XCTestCase {
    private var sourceDirectory: URL {
        // Repository root: tests live under ios/Packages/PalmonCore/Tests/PalmonCoreTests.
        var url = URL(fileURLWithPath: #filePath)
        for _ in 0..<6 { url.deleteLastPathComponent() }
        return url
    }

    private func withCatalogCopy(_ body: (URL) throws -> Void) throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        for file in CatalogLoader.filenames {
            try FileManager.default.copyItem(at: sourceDirectory.appendingPathComponent(file), to: directory.appendingPathComponent(file))
        }
        try body(directory)
    }

    func testCanonicalDatasetLoadsAndMatchesVerifiedCounts() throws {
        let catalog = try CatalogLoader.load(directory: sourceDirectory)
        let s = catalog.summary
        XCTAssertEqual(s.technologyTreeCount, 19)
        XCTAssertEqual(s.technologyCount, 448)
        XCTAssertEqual(s.technologyLevelCount, 3148)
        XCTAssertEqual(s.buildingTypeCount, 43)
        XCTAssertEqual(s.enabledBuildingTypeCount, 35)
        XCTAssertEqual(s.buildingInstanceCount, 65)
        XCTAssertEqual(s.buildingLevelCount, 2620)
        XCTAssertEqual(s.fateCount, 36)
        XCTAssertEqual(s.visibleFateCount, 36)
        XCTAssertEqual(s.technologyVersion, "0.5.541")
        XCTAssertNil(s.buildingVersion)
    }

    func testBuildingDecimalStagesAndLargeCostsArePreserved() throws {
        let catalog = try CatalogLoader.load(directory: sourceDirectory)
        let building = try XCTUnwrap(catalog.buildings.buildings.first { $0.displayName == "Camp" })
        let first = try XCTUnwrap(building.levels.first { $0.levelLabel == "1" })
        let peak = try XCTUnwrap(building.levels.first { $0.levelLabel == "30-1" })
        XCTAssertEqual(first.id, peak.id)
        XCTAssertEqual(peak.level, Decimal(string: "30.1"))
        let instance = try XCTUnwrap(catalog.buildingInstances.first { $0.building.id == building.id })
        XCTAssertNotEqual(instance.levelID(first), instance.levelID(peak))
        XCTAssertEqual(building.levels.last?.cost["Gold"], 4_300_000_000)
    }

    func testMultiSlotIDsAndExclusions() throws {
        let catalog = try CatalogLoader.load(directory: sourceDirectory)
        let slots = catalog.buildingInstances.filter { $0.building.buildType == 3 }
        XCTAssertEqual(slots.count, 4)
        let base = try XCTUnwrap(slots.first).building.id
        XCTAssertEqual(slots.map(\.id), [base, base + "#2", base + "#3", base + "#4"])
        XCTAssertTrue(catalog.buildings.buildings.contains { $0.displayName == "Generator" })
        XCTAssertFalse(catalog.buildingInstances.contains { $0.building.displayName == "Generator" })
        XCTAssertEqual(catalog.buildingInstances.filter { $0.building.displayName == "Tomato Farm" }.count, 1)
        XCTAssertFalse(catalog.buildingInstances.contains { $0.building.displayName == "Storehouse" })
        XCTAssertEqual(catalog.buildingInstances.filter { $0.building.displayName == "Pumpkin Farm" }.count, 1)
        XCTAssertFalse(catalog.buildingInstances.contains { $0.building.displayName == "Guild Hall" })
    }

    func testMissingFileRejected() throws {
        try withCatalogCopy { directory in
            try FileManager.default.removeItem(at: directory.appendingPathComponent(CatalogLoader.filenames[0]))
            XCTAssertThrowsError(try CatalogLoader.load(directory: directory)) { error in
                guard let catalogError = error as? CatalogError, case .missingFile(let name) = catalogError, name == "techtrees_final.json" else {
                    return XCTFail("Unexpected error: \(error)")
                }
            }
        }
    }

    func testCorruptJSONRejected() throws {
        try withCatalogCopy { directory in
            try Data("not json".utf8).write(to: directory.appendingPathComponent(CatalogLoader.filenames[2]))
            XCTAssertThrowsError(try CatalogLoader.load(directory: directory)) { error in
                guard let catalogError = error as? CatalogError, case .decoding(let name, _) = catalogError, name == "fates_final.json" else {
                    return XCTFail("Unexpected error: \(error)")
                }
            }
        }
    }

    func testDuplicateFateIDsRejected() throws {
        try withCatalogCopy { directory in
            let url = directory.appendingPathComponent(CatalogLoader.filenames[2])
            var document = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
            var fates = try XCTUnwrap(document["fates"] as? [[String: Any]])
            fates.append(try XCTUnwrap(fates.first))
            document["fates"] = fates
            try JSONSerialization.data(withJSONObject: document).write(to: url)
            XCTAssertThrowsError(try CatalogLoader.load(directory: directory)) { error in
                guard let catalogError = error as? CatalogError, case .invalid(let reason) = catalogError else {
                    return XCTFail("Unexpected error: \(error)")
                }
                XCTAssertTrue(reason.contains("Duplicate fate group"))
            }
        }
    }

    func testBuffSourceAcceptsRowsAndEmptyObjectsButRejectsUnexpectedShapes() throws {
        let decoder = JSONDecoder()
        XCTAssertEqual(try decoder.decode(SourceBuffRows.self, from: Data("{}".utf8)).rows, [])
        XCTAssertEqual(try decoder.decode(SourceBuffRows.self, from: Data("[[537,500]]".utf8)).rows, [[537, 500]])
        XCTAssertThrowsError(try decoder.decode(SourceBuffRows.self, from: Data("{\"unexpected\":1}".utf8)))
    }
}
