import Foundation
import XCTest
@testable import PalmonCore

final class CalculatorToolTests: XCTestCase {
    func testStableIdentifiersAndOrder() {
        XCTAssertEqual(CalculatorTool.allCases.map(\.id), ["technology", "buildings", "achievements"])
    }

    func testRoundTrip() throws {
        for tool in CalculatorTool.allCases {
            let data = try JSONEncoder().encode(tool)
            XCTAssertEqual(try JSONDecoder().decode(CalculatorTool.self, from: data), tool)
        }
    }

    func testUnknownIdentifierRejected() {
        XCTAssertThrowsError(try JSONDecoder().decode(CalculatorTool.self, from: Data("\"unknown\"".utf8)))
    }
}
