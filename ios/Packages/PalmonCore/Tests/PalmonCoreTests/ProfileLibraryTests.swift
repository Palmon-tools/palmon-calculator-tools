import Foundation
import XCTest
@testable import PalmonCore

final class ProfileLibraryTests: XCTestCase {
    private func catalog() throws -> PalmonCatalog {
        var url=URL(fileURLWithPath:#filePath)
        for _ in 0..<6 { url.deleteLastPathComponent() }
        return try CatalogLoader.load(directory:url)
    }
    private func withStore(_ body:(ProfileLibraryStore)throws->Void)throws {
        let directory=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:directory) }
        try body(.init(directory:directory))
    }

    func testMigrationPreservesValidProgressAndOriginalFiles() throws {
        let cat=try catalog()
        try withStore { store in
            let tech=TechnologyProgress(levels:[try XCTUnwrap(cat.technology.trees.first?.techs.first?.id):1])
            let building=BuildingProgress(levels:["pgame_buildingname3":10,"pgame_buildingname3#2":15,"pgame_buildingname24#2":10,"pgame_buildingname5":8,"pgame_buildingname59":8],targets:["pgame_buildingname3":20])
            let fate=FateProgress(stages:["1":6,"4":3])
            let t=TechnologyProgressStore(fileURL:store.directory.appendingPathComponent("technology-progress-v1.json"))
            let b=BuildingProgressStore(fileURL:store.directory.appendingPathComponent("building-progress-v1.json"))
            let f=FateProgressStore(fileURL:store.directory.appendingPathComponent("fate-progress-v1.json"))
            try t.save(tech);try b.save(building);try f.save(fate)
            let state=try store.loadOrMigrate(defaultName:"Default",catalog:cat)
            XCTAssertEqual(state.active?.technology,tech)
            XCTAssertEqual(state.active?.buildings.levels,["pgame_buildingname3":10])
            XCTAssertEqual(state.active?.buildings.targets,["pgame_buildingname3":20])
            XCTAssertEqual(state.active?.achievements.stages,["4":3])
            XCTAssertEqual(try b.load(),building)
            XCTAssertEqual(try f.load(),fate)
            XCTAssertEqual(try store.loadOrMigrate(defaultName:"Different",catalog:cat),state)
        }
    }

    func testProfilesIndependentAndDurable() throws {
        let cat=try catalog()
        try withStore { store in
            var state=try store.loadOrMigrate(defaultName:"First",catalog:cat)
            let first=state.activeID
            state.profiles[0].achievements.stages=["4":3]
            try state.create(name:" Second ")
            let second=state.activeID
            XCTAssertNotEqual(first,second)
            XCTAssertEqual(state.active?.name,"Second")
            XCTAssertEqual(state.active?.achievements.stages,[:])
            state.profiles[1].achievements.stages=["4":5]
            try state.activate(first)
            XCTAssertEqual(state.active?.achievements.stages,["4":3])
            try state.rename(second,name:"Renamed")
            try store.save(state)
            let reloaded=try store.loadOrMigrate(defaultName:"Ignored",catalog:cat)
            XCTAssertEqual(reloaded,state)
        }
    }

    func testBackupRoundTripAndRecoveryCopy() throws {
        let cat=try catalog()
        try withStore { store in
            var a=try store.loadOrMigrate(defaultName:"First",catalog:cat)
            let original=try Data(contentsOf:store.fileURL)
            try a.create(name:"Second")
            let verified=try store.decodeBackup(store.encodeBackup(a))
            try verified.verifyCompatibility(with:cat)
            try store.restore(verified)
            let files=try FileManager.default.contentsOfDirectory(at:store.directory,includingPropertiesForKeys:nil)
            let recovery=try XCTUnwrap(files.first { $0.lastPathComponent.hasPrefix("profiles-before-restore-") })
            XCTAssertEqual(try Data(contentsOf:recovery),original)
            XCTAssertEqual(try store.loadOrMigrate(defaultName:"Ignored",catalog:cat),a)
        }
    }

    func testRejectUnknownCatalogDataAndUnsupportedBackup() throws {
        let cat=try catalog()
        try withStore { store in
            var state=try store.loadOrMigrate(defaultName:"First",catalog:cat)
            state.profiles[0].buildings.levels["pgame_buildingname3#2"]=10
            XCTAssertThrowsError(try state.verifyCompatibility(with:cat))
            XCTAssertThrowsError(try store.decodeBackup(Data("{}".utf8)))
        }
    }

    func testCorruptionIsNotSilentlyRemigratedAndLastProfileProtected() throws {
        let cat=try catalog()
        try withStore { store in
            var state=try store.loadOrMigrate(defaultName:"First",catalog:cat)
            XCTAssertThrowsError(try state.delete(state.activeID))
            XCTAssertThrowsError(try state.create(name:"  "))
            let data=Data("broken".utf8)
            try data.write(to:store.fileURL)
            XCTAssertThrowsError(try store.loadOrMigrate(defaultName:"First",catalog:cat))
            XCTAssertEqual(try Data(contentsOf:store.fileURL),data)
        }
    }
}
