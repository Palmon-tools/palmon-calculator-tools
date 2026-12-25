import Foundation
import XCTest
@testable import PalmonCore

final class BuildingCalculatorTests:XCTestCase {
    private struct FixtureSet:Decodable {
        let sourceCommit:String
        let cases:[Fixture]
    }
    private struct Fixture:Decodable {
        let name:String
        let levels:[String:Decimal]
        let targets:[String:Decimal]
        let tech:[String:Int]
        let modifiers:BuildingModifiers
        let grand:BuildingTotals
        let instances:[String:BuildingTotals]
        let factors:BuildingFactors
    }
    private func calculator() throws -> BuildingCalculator {
        var url=URL(fileURLWithPath:#filePath)
        for _ in 0..<6 { url.deleteLastPathComponent() }
        return BuildingCalculator(instances:try CatalogLoader.load(directory:url).buildingInstances)
    }
    func testSixWebGoldensForAll73Instances() throws {
        let calc=try calculator()
        let url=try XCTUnwrap(Bundle.module.url(forResource:"building_reference",withExtension:"json"))
        let set=try JSONDecoder().decode(FixtureSet.self,from:Data(contentsOf:url))
        XCTAssertEqual(set.sourceCommit,"9f5875bd8f99fe1b595d5944b5989d973241b4f3")
        XCTAssertEqual(set.cases.count,6)
        for f in set.cases {
            let result=try calc.evaluate(.init(levels:f.levels,targets:f.targets,modifiers:f.modifiers),technologyLevels:f.tech)
            XCTAssertEqual(result.instances.count,73,f.name)
            XCTAssertEqual(Set(result.instances.keys),Set(f.instances.keys),f.name)
            XCTAssertEqual(result.grand,f.grand,f.name)
            for (key,expected) in f.instances { XCTAssertEqual(result.instances[key],expected,"\(f.name): \(key)") }
            XCTAssertEqual(result.factors,f.factors,f.name)
        }
    }
    func testPeakAndIndependentSlots() throws {
        let c=try calculator()
        let item=try XCTUnwrap(c.instances.first { $0.slot==2 && c.maximum($0)>10 })
        let first=try XCTUnwrap(c.instances.first { $0.building.id==item.building.id && $0.slot==1 })
        let p=BuildingProgress(levels:[item.id:10],targets:[item.id:20])
        XCTAssertEqual(c.current(first,p),0)
        XCTAssertEqual(c.current(item,p),10)
        XCTAssertEqual(c.target(item,p),20)
        let peak=try XCTUnwrap(c.instances.first { c.sequence($0).contains(Decimal(string:"30.1")!) })
        XCTAssertEqual(c.snap(Decimal(string:"30.19")!,for:peak),Decimal(string:"30.1")!)
    }
    func testTargetBelowCurrentAndMaxed() throws {
        let c=try calculator()
        let i=try XCTUnwrap(c.instances.first)
        let p=BuildingProgress(levels:[i.id:c.maximum(i)],targets:[i.id:0])
        let snapshot=try c.evaluate(p)
        XCTAssertEqual(snapshot.instances[i.id],BuildingTotals())
    }
    func testDevelopmentAndDesertOnlyBonuses() throws {
        let c=try calculator()
        var m=BuildingModifiers();m.desertAdvEng=5;m.desertSandcraft=5
        let a=try c.evaluate(.init())
        let b=try c.evaluate(.init(modifiers:m))
        for i in c.instances where !(71...75).contains(i.building.buildType) {
            XCTAssertEqual(a.instances[i.id],b.instances[i.id])
        }
        let f=c.factors(.init(),technologyLevels:["tech_name_new_100900_9_title":5,"tech_name_new_100100_1_title":4,"new_tech_name_000014_name":3])
        XCTAssertEqual(f.developmentResourcePct,2.5)
        XCTAssertEqual(f.developmentSpeedPct,4)
        XCTAssertEqual(f.masterMasonMinutes,6)
    }
    func testImportExportWithTargetsAndModifiers() throws {
        let c=try calculator()
        let i=try XCTUnwrap(c.instances.first { c.maximum($0)>10 })
        var m=BuildingModifiers(); m.title=50
        let p=BuildingProgress(levels:[i.id:10],targets:[i.id:5],modifiers:m)
        let data=try BuildingLegacyFormat.exportProgress(p,calculator:c)
        let restored=try BuildingLegacyFormat.importProgress(data,calculator:c,modifiers:m)
        XCTAssertEqual(restored,p)
        XCTAssertThrowsError(try BuildingLegacyFormat.importProgress(Data("{\"unknown\":2}".utf8),calculator:c))
        XCTAssertThrowsError(try BuildingLegacyFormat.importProgress(Data("[]".utf8),calculator:c))
    }
    func testResourceDisplayOnlyUsesMAndB() {
        let locale = Locale(identifier:"en_US")
        XCTAssertEqual(ResourceDisplay.compact(999_999,locale:locale),"999,999")
        XCTAssertEqual(ResourceDisplay.compact(1_250_000,locale:locale),"1.25 M")
        XCTAssertEqual(ResourceDisplay.compact(7_800_000_000,locale:locale),"7.8 B")
        XCTAssertEqual(ResourceDisplay.compact(1_250_000_000_000,locale:locale),"1,250 B")
        XCTAssertEqual(ResourceDisplay.compact(1_250_000,locale:Locale(identifier:"de_DE")),"1,25 M")
    }
    func testAtomicStorageAndCorruptFile() throws {
        let folder=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:folder) }
        let store=BuildingProgressStore(fileURL:folder.appendingPathComponent("building.json"))
        XCTAssertEqual(try store.load(),.init())
        let p=BuildingProgress(levels:["a":Decimal(string:"30.1")!],targets:["a":35])
        try store.save(p)
        XCTAssertEqual(try store.load(),p)
        let bad=Data("broken".utf8);try bad.write(to:store.fileURL)
        XCTAssertThrowsError(try store.load())
        XCTAssertEqual(try Data(contentsOf:store.fileURL),bad)
    }
}
