import Foundation
import XCTest
@testable import PalmonCore

final class AppLanguageTests: XCTestCase {
    func testSevenExplicitLanguagesAndSystemDefault() {
        let explicit = AppLanguage.allCases.filter { $0 != .system }
        XCTAssertEqual(explicit.map(\.rawValue), ["de", "en", "ja", "ko", "zh-Hans", "zh-Hant", "th"])
        XCTAssertEqual(AppLanguage.resolve(nil), .system)
        XCTAssertEqual(AppLanguage.resolve(""), .system)
        XCTAssertEqual(AppLanguage.resolve("vi"), .system)
        XCTAssertEqual(AppLanguage.resolve("id"), .system)
    }

    func testLanguageSelectionRoundTripAndLocale() {
        let system = Locale(identifier: "de_DE")
        XCTAssertEqual(AppLanguage.system.locale(system: system), system)
        for option in AppLanguage.allCases where option != .system {
            let loaded = AppLanguage.resolve(option.rawValue)
            XCTAssertEqual(loaded, option)
            XCTAssertEqual(loaded.locale(system: system), Locale(identifier: option.rawValue))
            XCTAssertFalse(loaded.nativeName.isEmpty)
        }
    }

    func testStoredPreferenceIsIndependentOfProfileData() throws {
        let suite = "PalmonLanguageTest-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let profile = PlayerProfile(name: "Test")
        let library = ProfileLibrary(profiles: [profile], activeID: profile.id)
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = ProfileLibraryStore(directory: folder)
        try store.save(library)
        let before = try Data(contentsOf: store.fileURL)
        defaults.set(AppLanguage.ja.rawValue, forKey: AppLanguage.preferenceKey)
        XCTAssertEqual(AppLanguage.resolve(defaults.string(forKey: AppLanguage.preferenceKey)), .ja)
        defaults.set(AppLanguage.system.rawValue, forKey: AppLanguage.preferenceKey)
        XCTAssertEqual(AppLanguage.resolve(defaults.string(forKey: AppLanguage.preferenceKey)), .system)
        let after = try Data(contentsOf: store.fileURL)
        XCTAssertEqual(after, before)
        XCTAssertEqual(try store.decodeBackup(after), library)
    }

    func testHelpTopicsHaveStableUniqueKeys() {
        let keys = InputHelpTopic.allCases.map(\.localizationKey)
        XCTAssertEqual(keys.count, 43)
        XCTAssertEqual(keys.count, Set(keys).count)
        XCTAssertTrue(keys.contains("help.palmonBuilding"))
        XCTAssertTrue(keys.contains("help.currentFate"))
    }
}
