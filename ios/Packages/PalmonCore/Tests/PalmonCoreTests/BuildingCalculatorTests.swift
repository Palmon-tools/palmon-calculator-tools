import Foundation
import XCTest
@testable import PalmonCore

final class BuildingCalculatorTests:XCTestCase {
    private struct FixtureSet:Decodable {
        let sourceCommit:String
        let cases:[Fixture]
    }
    private struct FixtureDisplay:Decodable {
        let grand:String
        let instances:[String:String]
    }
    private struct Fixture:Decodable {
        let name:String
        let levels:[String:Decimal]
        let targets:[String:Decimal]
        let tech:[String:Int]
        let modifiers:BuildingModifiers
        let grand:BuildingTotals
        let instances:[String:BuildingTotals]
        let display:FixtureDisplay
        let factors:BuildingFactors
    }
    private func calculator() throws -> BuildingCalculator {
        var url=URL(fileURLWithPath:#filePath)
        for _ in 0..<6 { url.deleteLastPathComponent() }
        return BuildingCalculator(instances:try CatalogLoader.load(directory:url).buildingInstances)
    }
    func testNineWebGoldensForAll73Instances() throws {
        let calc=try calculator()
        let url=try XCTUnwrap(Bundle.module.url(forResource:"building_reference",withExtension:"json"))
        let set=try JSONDecoder().decode(FixtureSet.self,from:Data(contentsOf:url))
        XCTAssertEqual(set.sourceCommit,"9f5875bd8f99fe1b595d5944b5989d973241b4f3")
        XCTAssertEqual(set.cases.count,9)
        for f in set.cases {
            let result=try calc.evaluate(.init(levels:f.levels,targets:f.targets,modifiers:f.modifiers),technologyLevels:f.tech)
            XCTAssertEqual(result.instances.count,73,f.name)
            XCTAssertEqual(Set(result.instances.keys),Set(f.instances.keys),f.name)
            XCTAssertEqual(result.grand,f.grand,f.name)
            XCTAssertEqual(DurationDisplay.webCompact(Double(result.grand.adjustedTimeSeconds)),f.display.grand,f.name)
            for (key,expected) in f.instances {
                let actual = try XCTUnwrap(result.instances[key])
                XCTAssertEqual(actual,expected,"\(f.name): \(key)")
                XCTAssertEqual(DurationDisplay.webCompact(Double(actual.adjustedTimeSeconds)),f.display.instances[key],"\(f.name): \(key)")
            }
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
    func testWebDurationTruncationAndExactElapsedTime() {
        let locale=Locale(identifier:"en_US")
        XCTAssertEqual(DurationDisplay.webCompact(0),"0s")
        XCTAssertEqual(DurationDisplay.webCompact(59.6),"60s")
        XCTAssertEqual(DurationDisplay.webCompact(3599),"59m")
        XCTAssertEqual(DurationDisplay.webCompact(3601),"1h")
        XCTAssertEqual(DurationDisplay.webCompact(86459),"1d")
        XCTAssertEqual(DurationDisplay.webCompact(495481),"5d 17h")
        XCTAssertEqual(DurationDisplay.exact(495481,locale:locale),"5d 17h 38m 1s")
        XCTAssertEqual(DurationDisplay.webCompact(1483806598),"17173d 16h")
        XCTAssertEqual(DurationDisplay.exact(1483806598,locale:locale),"17173d 16h 29m 58s")
        XCTAssertEqual(DurationDisplay.exact(32820,locale:locale),"9h 7m 0s")
    }
    func testMarcelArmigoHut31Point1To35Screenshot() throws {
        let c=try calculator()
        let i=try XCTUnwrap(c.instances.first { $0.building.buildType == 3 && $0.slot == 1 })
        var m=BuildingModifiers()
        m.vip=50; m.lifetimePass=true; m.monthlyPass=true; m.sanctumPct=20
        m.allianceTechPct=10; m.masterBuilderPct=25; m.builderClassPct=5
        m.builderPassionMin=180; m.palmonBuildMin=357
        m.desertAdvEng=5; m.desertAdvEng2=5; m.desertAdvEng3=5
        m.desertExpansion=5; m.desertExpansion2=5; m.desertExpansion3=5
        let tech=Dictionary(uniqueKeysWithValues:["tech_name_new_100900_9_title","tech_name_new_100100_1_title","tech_name_new_101600_16_title","tech_name_new_102300_23_title","tech_name_new_103000_30_title","new_tech_name_000014_name"].map{($0,5)})
        let p=BuildingProgress(levels:[i.id:Decimal(string:"31.1")!],targets:[i.id:35],modifiers:m)
        let result=try c.evaluate(p,technologyLevels:tech)
        let total=try XCTUnwrap(result.instances[i.id])
        XCTAssertEqual(total.stages,19)
        XCTAssertEqual(total.rawTimeSeconds,83_900_000)
        XCTAssertEqual(total.adjustedTimeSeconds,31_036_785)
        XCTAssertEqual(DurationDisplay.webCompact(Double(total.rawTimeSeconds)),"971d 1h")
        XCTAssertEqual(DurationDisplay.webCompact(Double(total.adjustedTimeSeconds)),"359d 5h")
        let first=try XCTUnwrap(c.upcoming(i,p).first)
        XCTAssertEqual(first.level,Decimal(string:"31.2")!)
        let stage=try c.levelBreakdown(first,type:i.building.buildType,modifiers:m,factors:result.factors)
        XCTAssertEqual(stage.rawTimeSeconds,2_200_000)
        XCTAssertEqual(stage.adjustedTimeSeconds,797_368)
        XCTAssertEqual(DurationDisplay.exact(Double(stage.adjustedTimeSeconds)),"9d 5h 29m 28s")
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
