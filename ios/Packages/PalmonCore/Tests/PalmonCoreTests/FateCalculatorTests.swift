import Foundation
import XCTest
@testable import PalmonCore

final class FateCalculatorTests:XCTestCase {
    private struct FixtureSet:Decodable {
        let sourceCommit:String
        let cases:[Fixture]
    }
    private struct Fixture:Decodable {
        let name:String
        let stages:[String:Int]
        let showHidden:Bool
        let hideDone:Bool
        let query:String
        let totals:FateTotals
        let visible:[Int]
        let perFate:[String:FateResult]
    }
    private func calculator()throws->FateCalculator {
        var url=URL(fileURLWithPath:#filePath)
        for _ in 0..<6 {url.deleteLastPathComponent()}
        return FateCalculator(catalog:try CatalogLoader.load(directory:url).fates)
    }
    func testNineActualWebGoldensForAll39Fates()throws {
        let c=try calculator()
        let url=try XCTUnwrap(Bundle.module.url(forResource:"fate_reference",withExtension:"json"))
        let set=try JSONDecoder().decode(FixtureSet.self,from:Data(contentsOf:url))
        XCTAssertEqual(set.sourceCommit,"9f5875bd8f99fe1b595d5944b5989d973241b4f3")
        XCTAssertEqual(set.cases.count,9)
        for f in set.cases {
            let p=FateProgress(stages:f.stages)
            let actual=try c.evaluate(p,showHidden:f.showHidden)
            XCTAssertEqual(actual.totals,f.totals,f.name)
            XCTAssertEqual(actual.fates,f.perFate,f.name)
            XCTAssertEqual(c.filtered(p,showHidden:f.showHidden,hideDone:f.hideDone,query:f.query).map(\.group),f.visible,f.name)
        }
    }
    func testStageZeroFreeActivationAndFinalStage()throws {
        let c=try calculator(),f=try XCTUnwrap(c.fates.first)
        let zero=FateProgress(),one=FateProgress(stages:[String(f.group):1]),six=FateProgress(stages:[String(f.group):6])
        XCTAssertNil(c.nextCost(f,zero))
        XCTAssertEqual(try c.result(f,progress:zero).remaining,try c.result(f,progress:one).remaining)
        XCTAssertEqual(try c.result(f,progress:zero).power,0)
        XCTAssertEqual(try c.result(f,progress:one).power,f.levels[0].power)
        XCTAssertEqual(c.nextCost(f,one)?.count,f.levels[0].upgradeCost?.count)
        XCTAssertTrue(try c.result(f,progress:six).remaining.isEmpty)
        XCTAssertNil(c.nextCost(f,six))
    }
    func testHiddenOnlyIncludedWhenEnabled()throws {
        let c=try calculator()
        let p=FateProgress(stages:Dictionary(uniqueKeysWithValues:c.fates.map { (String($0.group),6) }))
        let visible=try c.evaluate(p),full=try c.evaluate(p,showHidden:true)
        XCTAssertEqual(visible.totals.count,36)
        XCTAssertEqual(full.totals.count,39)
        XCTAssertEqual(visible.totals.maxed,36)
        XCTAssertEqual(full.totals.maxed,39)
        XCTAssertTrue(full.totals.remaining.isEmpty)
    }
    func testStageAbsoluteNotCumulativeAndPercentSeparate()throws {
        let c=try calculator()
        let p=FateProgress(stages:Dictionary(uniqueKeysWithValues:c.fates.map { (String($0.group),6) }))
        let actual=try c.evaluate(p,showHidden:true)
        XCTAssertEqual(actual.totals.power,c.fates.reduce(0) { $0 + ($1.levels.last?.power ?? 0) })
        XCTAssertNotNil(actual.totals.stats["All Palmon Attack"])
        XCTAssertNotNil(actual.totals.stats["All Palmon Attack|%"])
    }
    func testRequirementStatusDoesNotBlockManualPlanning()throws {
        let c=try calculator()
        let f=try XCTUnwrap(c.fates.first { $0.requiresFate != nil })
        let req=try XCTUnwrap(f.requiresFate)
        let prerequisite=try XCTUnwrap(c.fates.first { $0.name==req.name })
        var p=FateProgress(stages:[String(f.group):3])
        XCTAssertFalse(c.prerequisiteMet(req,p))
        XCTAssertEqual(try c.result(f,progress:p).stage,3)
        p.stages[String(prerequisite.group)]=6
        XCTAssertTrue(c.prerequisiteMet(req,p))
    }
    func testImportLimitsAndUnknownKeys()throws {
        let c=try calculator()
        let p=try FateLegacyFormat.importStages(Data("{\"1\":99,\"2\":-5,\"3\":\"4junk\",\"99999\":6}".utf8),calculator:c)
        XCTAssertEqual(p.stages,["1":6,"2":0,"3":4])
        XCTAssertEqual(try FateLegacyFormat.importStages(FateLegacyFormat.exportStages(p,calculator:c),calculator:c),p)
        XCTAssertThrowsError(try FateLegacyFormat.importStages(Data("{\"99999\":6}".utf8),calculator:c))
        XCTAssertThrowsError(try FateLegacyFormat.importStages(Data("[]".utf8),calculator:c))
    }
    func testAtomicPersistenceCorruptFilePreserved()throws {
        let dir=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer {try? FileManager.default.removeItem(at:dir)}
        let store=FateProgressStore(fileURL:dir.appendingPathComponent("fate.json"))
        XCTAssertEqual(try store.load(),.init())
        let p=FateProgress(stages:["4":3,"12":6]);try store.save(p)
        XCTAssertEqual(try store.load(),p)
        let bad=Data("broken".utf8);try bad.write(to:store.fileURL)
        XCTAssertThrowsError(try store.load())
        XCTAssertEqual(try Data(contentsOf:store.fileURL),bad)
    }
}
