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

    func testStableErrorClassificationForImportStorageAndCatalog() {
        XCTAssertEqual(AppFailure.classify(TechnologyProgressError.invalidImport).key, "error.invalidImport")
        XCTAssertEqual(AppFailure.classify(BuildingError.unknownKeys).key, "error.noKnownEntries")
        XCTAssertEqual(AppFailure.classify(FateCalculationError.unsupportedVersion).key, "error.schema")
        XCTAssertEqual(AppFailure.classify(ProfileError.staleSession).key, "error.staleSession")
        XCTAssertEqual(AppFailure.classify(CocoaError(.fileWriteOutOfSpace)).key, "error.storage")
        XCTAssertEqual(AppFailure.classify(URLError(.notConnectedToInternet)).key, "error.network")
        XCTAssertEqual(AppFailure.classify(CatalogUpdateError.invalidFile("techtrees_final.json")),
                       AppFailure(key: "error.catalogFile", argument: "techtrees_final.json"))
        XCTAssertEqual(AppFailure.classify(TechnologyProgressError.unsupportedVersion(99)),
                       AppFailure(key: "error.schemaVersion", argument: "99"))
    }

    func testExistingErrorCanRenderInAnotherLanguageWithoutChangingArgument() {
        let message = AppFailure.classify(ProfileError.incompatibleCatalog("Player %@"))
        XCTAssertEqual(message.rendered { _ in "Profile: %@" }, "Profile: Player %@")
        XCTAssertEqual(message.rendered { _ in "Profil %@ ist betroffen." }, "Profil Player %@ ist betroffen.")
        let decoder = DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "private technical details"))
        XCTAssertEqual(AppFailure.classify(decoder), AppFailure(key: "error.invalidImport"))
    }

    func testExplicitLocaleControlsResourceAndDecimalPresentation() {
        let germanDevice = Locale(identifier: "de_DE")
        let englishDevice = Locale(identifier: "en_US")
        let en = AppLanguage.en.locale(system: germanDevice)
        let de = AppLanguage.de.locale(system: englishDevice)
        XCTAssertEqual(ResourceDisplay.compact(1_250_000, locale: en), "1.25 M")
        XCTAssertEqual(ResourceDisplay.compact(1_250_000_000, locale: de), "1,25 B")
        XCTAssertEqual(DurationDisplay.exact(1.25, locale: en), "1.25s")
        XCTAssertEqual(DurationDisplay.exact(1.25, locale: de), "1,25s")
        XCTAssertEqual(DurationDisplay.webCompact(90061), "1d 1h")
        XCTAssertEqual(AppLanguage.system.locale(system: germanDevice), germanDevice)
    }
}
