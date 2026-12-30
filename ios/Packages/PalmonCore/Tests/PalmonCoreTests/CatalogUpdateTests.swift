import Foundation
import XCTest
@testable import PalmonCore

final class CatalogUpdateTests: XCTestCase {
    private func bundled() throws -> CatalogSnapshot {
        var url = URL(fileURLWithPath: #filePath)
        for _ in 0..<6 { url.deleteLastPathComponent() }
        return try CatalogSnapshot.bundled(directory: url)
    }
    private func release(_ number: Int, from base: CatalogSnapshot) -> CatalogSnapshot {
        CatalogSnapshot(manifest: CatalogManifest(release: number, sourceCommit: base.manifest.sourceCommit, files: base.manifest.files), files: base.files)
    }
    private func withStore(_ body: (CatalogUpdateStore) throws -> Void) throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        try body(.init(directory: directory))
    }
    func testRealBundledManifestAndCatalog() throws {
        let snapshot = try bundled()
        let catalog = try snapshot.validatedCatalog()
        XCTAssertGreaterThan(snapshot.manifest.release, 0)
        XCTAssertEqual(catalog.summary.buildingInstanceCount, 65)
        XCTAssertEqual(catalog.summary.fateCount, 36)
    }
    func testManifestRejectsUnexpectedPathsAndSchema() throws {
        let base = try bundled().manifest
        var entries = base.files
        entries[0] = .init(name: "../unexpected.json", bytes: entries[0].bytes, sha256: entries[0].sha256)
        XCTAssertThrowsError(try CatalogManifest(release: 2, sourceCommit: base.sourceCommit, files: entries).validate())
        XCTAssertThrowsError(try CatalogManifest(schema: 2, release: 2, sourceCommit: base.sourceCommit, files: base.files).validate())
        XCTAssertThrowsError(try CatalogManifest(release: 2, sourceCommit: "main", files: base.files).validate())
        XCTAssertThrowsError(try CatalogManifest.parse(Data(repeating: 0, count: CatalogManifest.maxManifestBytes + 1)))
    }
    func testTamperedAndMissingFilesRejected() throws {
        let base = try bundled()
        var files = base.files
        let key = try XCTUnwrap(files.keys.first)
        var bytes = try XCTUnwrap(files[key])
        bytes[bytes.startIndex] ^= 1
        files[key] = bytes
        XCTAssertThrowsError(try CatalogSnapshot(manifest: base.manifest, files: files).validatedCatalog())
        files.removeValue(forKey: key)
        XCTAssertThrowsError(try CatalogSnapshot(manifest: base.manifest, files: files).validatedCatalog())
    }
    func testHashValidButInvalidSchemaRejected() throws {
        let base = try bundled()
        let name = CatalogLoader.filenames[0]
        let bad = Data("{}".utf8)
        var files = base.files
        files[name] = bad
        let entries = base.manifest.files.map { $0.name == name ? CatalogManifest.FileEntry(name: name, bytes: bad.count, sha256: CatalogSnapshot.digest(bad)) : $0 }
        let manifest = CatalogManifest(release: base.manifest.release + 1, sourceCommit: base.manifest.sourceCommit, files: entries)
        XCTAssertThrowsError(try CatalogSnapshot(manifest: manifest, files: files).validatedCatalog())
    }
    func testInstallRollbackAndVersionSuppression() throws {
        let base = try bundled()
        let next = release(base.manifest.release + 1, from: base)
        let initial = CatalogUpdateState(current: base)
        XCTAssertThrowsError(try initial.installing(base))
        let installed = try initial.installing(next)
        XCTAssertEqual(installed.previous?.manifest.release, base.manifest.release)
        let rolled = try installed.rollingBack()
        XCTAssertEqual(rolled.current.manifest.release, base.manifest.release)
        XCTAssertEqual(rolled.highestRelease, next.manifest.release)
        XCTAssertThrowsError(try rolled.installing(next))
        XCTAssertNoThrow(try rolled.installing(next, allowRetry: true))
    }
    func testAtomicCacheRecoveryAndOfflineFallback() throws {
        let base = try bundled()
        try withStore { store in
            let next = release(base.manifest.release + 1, from: base)
            let initial = CatalogUpdateState(current: base)
            try store.save(initial.installing(next))
            let started = try store.startup(bundled: base)
            XCTAssertEqual(started.state.current.manifest.release, next.manifest.release)
            XCTAssertFalse(started.recovered)
            let corrupt = CatalogSnapshot(manifest: next.manifest, files: [:])
            try store.save(.init(current: corrupt, previous: base))
            let fallback = try store.startup(bundled: base)
            XCTAssertTrue(fallback.recovered)
            XCTAssertEqual(fallback.state.current.manifest.release, base.manifest.release)
            try Data("invalid cache".utf8).write(to: store.fileURL)
            XCTAssertTrue(try store.startup(bundled: base).recovered)
        }
    }
    func testCatalogCacheDoesNotWriteProfileFile() throws {
        let base = try bundled()
        try withStore { store in
            let profiles = ProfileLibraryStore(directory: store.directory)
            let catalog = try base.validatedCatalog()
            let library = try profiles.loadOrMigrate(defaultName: "Test", catalog: catalog)
            let before = try Data(contentsOf: profiles.fileURL)
            let newer = release(base.manifest.release + 1, from: base)
            try library.verifyCompatibility(with: newer.validatedCatalog())
            let installed = try CatalogUpdateState(current: base).installing(newer)
            try store.save(installed)
            try store.save(installed.rollingBack())
            XCTAssertEqual(try Data(contentsOf: profiles.fileURL), before)
        }
    }

    /// A synthetic in-memory catalog only; never publish its manifest or data.
    private func modifyingResearch(_ base: CatalogSnapshot,
                                   mutate: (inout [String: Any]) throws -> Void) throws -> CatalogSnapshot {
        let name = "techtrees_final.json"
        let original = try XCTUnwrap(base.files[name])
        var root = try XCTUnwrap(JSONSerialization.jsonObject(with: original) as? [String: Any])
        try mutate(&root)
        let changed = try JSONSerialization.data(withJSONObject: root, options: [.sortedKeys])
        var files = base.files
        files[name] = changed
        let entries = base.manifest.files.map { entry in
            entry.name == name
                ? CatalogManifest.FileEntry(name: name, bytes: changed.count, sha256: CatalogSnapshot.digest(changed))
                : entry
        }
        let manifest = CatalogManifest(release: base.manifest.release + 1,
                                       sourceCommit: base.manifest.sourceCommit, files: entries)
        return CatalogSnapshot(manifest: manifest, files: files)
    }

    func testChangedResearchCostInstallAndRollbackPreserveProfiles() throws {
        let base = try bundled()
        let beforeCatalog = try base.validatedCatalog()
        let first = try XCTUnwrap(beforeCatalog.technology.trees.first?.techs.first)
        let candidate = try modifyingResearch(base) { root in
            var trees = try XCTUnwrap(root["trees"] as? [[String: Any]])
            var techs = try XCTUnwrap(trees[0]["techs"] as? [[String: Any]])
            var levels = try XCTUnwrap(techs[0]["levels"] as? [[String: Any]])
            var cost = try XCTUnwrap(levels[1]["cost"] as? [String: Any])
            let old = try XCTUnwrap(cost["Lumber"] as? NSNumber)
            cost["Lumber"] = old.int64Value + 12345
            levels[1]["cost"] = cost
            techs[0]["levels"] = levels
            trees[0]["techs"] = techs
            root["trees"] = trees
        }
        let updatedCatalog = try candidate.validatedCatalog()
        XCTAssertNotEqual(candidate.manifest.files, base.manifest.files)
        try withStore { store in
            let profiles = ProfileLibraryStore(directory: store.directory)
            var library = try profiles.loadOrMigrate(defaultName: "Unfinished", catalog: beforeCatalog)
            try library.create(name: "Completed first level")
            library.profiles[1].technology.levels[first.id] = 1
            try profiles.save(library)
            let saved = try Data(contentsOf: profiles.fileURL)
            try library.verifyCompatibility(with: updatedCatalog)
            let oldCalc = TechnologyCalculator(catalog: beforeCatalog.technology)
            let newCalc = TechnologyCalculator(catalog: updatedCatalog.technology)
            let old = try oldCalc.evaluate(library.profiles[0].technology)
            let new = try newCalc.evaluate(library.profiles[0].technology)
            XCTAssertEqual(new.grand.rawResources["Lumber", default: 0] - old.grand.rawResources["Lumber", default: 0], 12345)
            XCTAssertEqual(new.grand.rawTimeSeconds, old.grand.rawTimeSeconds)
            let completedOld = try oldCalc.evaluate(library.profiles[1].technology)
            let completedNew = try newCalc.evaluate(library.profiles[1].technology)
            XCTAssertEqual(completedOld.grand, completedNew.grand)

            let installed = try CatalogUpdateState(current: base).installing(candidate)
            try store.save(installed)
            let restarted = try store.startup(bundled: base)
            XCTAssertEqual(restarted.state.current.manifest.release, candidate.manifest.release)
            XCTAssertEqual(try TechnologyCalculator(catalog: restarted.catalog.technology).evaluate(library.profiles[0].technology).grand, new.grand)
            let rollback = try installed.rollingBack()
            try library.verifyCompatibility(with: rollback.current.validatedCatalog())
            try store.save(rollback)
            let restored = try store.startup(bundled: base)
            XCTAssertEqual(try TechnologyCalculator(catalog: restored.catalog.technology).evaluate(library.profiles[0].technology).grand, old.grand)
            XCTAssertEqual(try Data(contentsOf: profiles.fileURL), saved)
        }
    }

    func testNewResearchIDAffectsCompatibilityAndCannotSilentlyRollback() throws {
        let base = try bundled()
        let before = try base.validatedCatalog()
        let syntheticID = "qa_future_technology_not_for_release"
        let candidate = try modifyingResearch(base) { root in
            var trees = try XCTUnwrap(root["trees"] as? [[String: Any]])
            var techs = try XCTUnwrap(trees[0]["techs"] as? [[String: Any]])
            var future = techs[0]
            future["name_key"] = syntheticID
            future["display_name"] = "QA future technology"
            future["icon_sprite_path"] = "qa_missing_icon"
            future["tech_type"] = 9999
            var levels = try XCTUnwrap(future["levels"] as? [[String: Any]])
            for i in levels.indices {
                levels[i]["id"] = 9_000_001 + i
                levels[i]["next"] = i == levels.count - 1 ? -1 : 9_000_002 + i
            }
            future["levels"] = levels
            techs.append(future)
            trees[0]["techs"] = techs
            trees[0]["tech_count"] = techs.count
            let total = try XCTUnwrap(trees[0]["total_levels"] as? Int)
            trees[0]["total_levels"] = total + levels.count - 1
            root["trees"] = trees
        }
        let futureCatalog = try candidate.validatedCatalog()
        XCTAssertEqual(futureCatalog.summary.technologyCount, before.summary.technologyCount + 1)
        let newTech = try XCTUnwrap(futureCatalog.technology.trees.flatMap(\.techs).first { $0.id == syntheticID })
        XCTAssertEqual(newTech.displayName, "QA future technology")
        XCTAssertEqual(newTech.iconSpritePath, "qa_missing_icon")

        try withStore { store in
            let profiles = ProfileLibraryStore(directory: store.directory)
            var library = try profiles.loadOrMigrate(defaultName: "Existing", catalog: before)
            try library.verifyCompatibility(with: futureCatalog)
            let installed = try CatalogUpdateState(current: base).installing(candidate)
            try store.save(installed)
            library.profiles[0].technology.levels[syntheticID] = 1
            try library.verifyCompatibility(with: futureCatalog)
            try profiles.save(library)
            let savedProfiles = try Data(contentsOf: profiles.fileURL)
            let savedCatalog = try Data(contentsOf: store.fileURL)
            let rollback = try installed.rollingBack()
            // The profile compatibility check is performed before cache writes,
            // as in ProfileManager.applyCatalog. No clamping or data loss allowed.
            XCTAssertThrowsError(try library.verifyCompatibility(with: rollback.current.validatedCatalog()))
            XCTAssertEqual(try Data(contentsOf: profiles.fileURL), savedProfiles)
            XCTAssertEqual(try Data(contentsOf: store.fileURL), savedCatalog)
            XCTAssertEqual(try store.startup(bundled: base).state.current.manifest.release, candidate.manifest.release)
        }
    }
}
