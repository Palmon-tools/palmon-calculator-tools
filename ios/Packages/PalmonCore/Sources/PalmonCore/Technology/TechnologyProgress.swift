import Foundation
import CoreFoundation

public struct TechnologyModifiers: Codable, Equatable, Sendable {
    public var title: Double = 0
    public var researchAid: Double = 0
    public var vip: Double = 0
    public var lifetimePass = false
    public var fieldlabSpeedPct1: Double = 0
    public var fieldlabSpeedPct2: Double = 0
    public var builderClassPct: Double = 0
    public var limudroidPct: Double = 0
    public var limudroidMinuteBonus: Double = 0
    public var scholarlyPassionMin: Double = 0
    public var guildOfficialPct: Double = 0
    public var sanctumPct: Double = 0
    public var allianceTechPct: Double = 0
    public var desertOfficialPct: Double = 0
    public var researchQueue = 1
    public var squad4Active = false
    public init() {}

    public func normalized() -> Self {
        var m = self
        func nonnegative(_ v: Double) -> Double { v.isFinite ? max(0, v) : 0 }
        m.title = nonnegative(title); m.researchAid = nonnegative(researchAid); m.vip = nonnegative(vip)
        m.fieldlabSpeedPct1 = nonnegative(fieldlabSpeedPct1); m.fieldlabSpeedPct2 = nonnegative(fieldlabSpeedPct2)
        m.builderClassPct = min(5, nonnegative(builderClassPct)); m.limudroidPct = nonnegative(limudroidPct)
        m.limudroidMinuteBonus = nonnegative(limudroidMinuteBonus); m.scholarlyPassionMin = nonnegative(scholarlyPassionMin)
        m.guildOfficialPct = nonnegative(guildOfficialPct); m.sanctumPct = nonnegative(sanctumPct)
        m.allianceTechPct = nonnegative(allianceTechPct); m.desertOfficialPct = nonnegative(desertOfficialPct)
        m.researchQueue = researchQueue == 2 ? 2 : 1
        return m
    }
}

public struct TechnologyProgress: Codable, Equatable, Sendable {
    public let schemaVersion: Int
    public var levels: [String: Int]
    public var modifiers: TechnologyModifiers

    public init(levels: [String: Int] = [:], modifiers: TechnologyModifiers = .init()) {
        self.schemaVersion = 1
        self.levels = levels
        self.modifiers = modifiers
    }
}

public enum TechnologyProgressError: LocalizedError {
    case unsupportedVersion(Int)
    case invalidImport
    case noKnownLevels

    public var errorDescription: String? {
        switch self {
        case .unsupportedVersion(let version): return "Unsupported progress schema version: \(version)"
        case .invalidImport: return "Expected a JSON object of technology keys and levels."
        case .noKnownLevels: return "No known technology levels found."
        }
    }
}

public struct TechnologyProgressStore: Sendable {
    public let fileURL: URL
    public init(fileURL: URL) { self.fileURL = fileURL }

    public func load() throws -> TechnologyProgress {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return .init() }
        let state = try JSONDecoder().decode(TechnologyProgress.self, from: Data(contentsOf: fileURL))
        guard state.schemaVersion == 1 else { throw TechnologyProgressError.unsupportedVersion(state.schemaVersion) }
        return state
    }

    public func save(_ state: TechnologyProgress) throws {
        guard state.schemaVersion == 1 else { throw TechnologyProgressError.unsupportedVersion(state.schemaVersion) }
        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .prettyPrinted]
        try encoder.encode(state).write(to: fileURL, options: .atomic)
    }
}

/// Web-compatible level-only files. Global modifiers remain local, as in the web export.
public enum TechnologyLegacyFormat {
    public static func exportLevels(_ levels: [String: Int], maximums: [String: Int]) throws -> Data {
        let cleaned = sanitize(levels, maximums: maximums)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .prettyPrinted]
        return try encoder.encode(cleaned)
    }

    public static func importLevels(_ data: Data, maximums: [String: Int]) throws -> [String: Int] {
        guard data.count <= 5 * 1024 * 1024,
              let raw = try? JSONSerialization.jsonObject(with: data),
              let object = raw as? [String: Any] else { throw TechnologyProgressError.invalidImport }
        var result: [String: Int] = [:]
        for (key, value) in object {
            guard let limit = maximums[key], let level = parseLevel(value, limit: limit) else { continue }
            result[key] = level
        }
        guard !result.isEmpty || object.isEmpty else { throw TechnologyProgressError.noKnownLevels }
        return result
    }

    public static func sanitize(_ levels: [String: Int], maximums: [String: Int]) -> [String: Int] {
        levels.reduce(into: [:]) { result, pair in
            if let limit = maximums[pair.key] { result[pair.key] = min(max(0, pair.value), limit) }
        }
    }

    private static func parseLevel(_ value: Any, limit: Int) -> Int? {
        let string: String
        if let n = value as? NSNumber {
            guard CFGetTypeID(n) != CFBooleanGetTypeID() else { return nil }
            string = n.stringValue
        } else if let s = value as? String {
            string = s
        } else { return nil }
        // parseInt-style decimal prefix; clamp without integer overflow.
        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        var chars = Array(trimmed.utf8)
        let negative = chars.first == 45
        if negative || chars.first == 43 { chars.removeFirst() }
        var total = 0
        var sawDigit = false
        for c in chars {
            guard (48...57).contains(c) else { break }
            sawDigit = true
            let digit = Int(c - 48)
            let (timesTen, overflow1) = total.multipliedReportingOverflow(by: 10)
            let (next, overflow2) = timesTen.addingReportingOverflow(digit)
            total = overflow1 || overflow2 ? limit : min(limit, next)
        }
        guard sawDigit else { return nil }
        return negative ? 0 : total
    }
}
