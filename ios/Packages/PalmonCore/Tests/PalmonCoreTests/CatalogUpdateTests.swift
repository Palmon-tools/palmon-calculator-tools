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
}
