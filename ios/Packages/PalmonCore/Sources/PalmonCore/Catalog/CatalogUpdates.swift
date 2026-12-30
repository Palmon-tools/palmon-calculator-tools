import Foundation
import CryptoKit

public struct CatalogManifest: Codable, Equatable, Sendable {
    public struct FileEntry: Codable, Equatable, Sendable {
        public let name: String
        public let bytes: Int
        public let sha256: String
        public init(name: String, bytes: Int, sha256: String) {
            self.name = name; self.bytes = bytes; self.sha256 = sha256
        }
    }
    public let schema: Int
    public let release: Int
    public let sourceCommit: String
    public let files: [FileEntry]
    public init(schema: Int = 1, release: Int, sourceCommit: String, files: [FileEntry]) {
        self.schema = schema; self.release = release; self.sourceCommit = sourceCommit; self.files = files
    }
    public static let maxManifestBytes = 16 * 1024
    public static let maxReleaseBytes = 16 * 1024 * 1024
    public func validate() throws {
        guard schema == 1, release > 0, release < Int.max,
              Self.isHex(sourceCommit, count: 40),
              files.count == CatalogLoader.filenames.count,
              Set(files.map(\.name)) == Set(CatalogLoader.filenames),
              files.allSatisfy({ $0.bytes > 0 && $0.bytes <= Self.maxReleaseBytes && Self.isHex($0.sha256, count: 64) }),
              files.reduce(0, { $0 + $1.bytes }) <= Self.maxReleaseBytes else { throw CatalogUpdateError.invalidManifest }
    }
    public static func parse(_ data: Data) throws -> Self {
        guard data.count <= maxManifestBytes else { throw CatalogUpdateError.invalidManifest }
        let manifest = try JSONDecoder().decode(Self.self, from: data)
        try manifest.validate()
        return manifest
    }
    private static func isHex(_ value: String, count: Int) -> Bool {
        value.utf8.count == count && value.utf8.allSatisfy { (48...57).contains($0) || (97...102).contains($0) }
    }
}

public enum CatalogUpdateError: LocalizedError {
    case invalidManifest, invalidFile(String), invalidResponse, oversized, notNewer, noRollback
    public var errorDescription: String? {
        switch self {
        case .invalidManifest: return "Invalid or unsupported catalog manifest."
        case .invalidFile(let file): return "Catalog integrity check failed: \(file)"
        case .invalidResponse: return "The catalog server returned an invalid response."
        case .oversized: return "Catalog download exceeds the permitted size."
        case .notNewer: return "The requested catalog release is not newer."
        case .noRollback: return "No previous catalog release is available."
        }
    }
}

public struct CatalogSnapshot: Codable, Sendable {
    public let manifest: CatalogManifest
    public let files: [String: Data]
    public init(manifest: CatalogManifest, files: [String: Data]) {
        self.manifest = manifest; self.files = files
    }
    public static func digest(_ bytes: Data) -> String {
        SHA256.hash(data: bytes).map { String(format: "%02x", $0) }.joined()
    }
    public func validatedCatalog() throws -> PalmonCatalog {
        try manifest.validate()
        guard Set(files.keys) == Set(CatalogLoader.filenames) else { throw CatalogUpdateError.invalidManifest }
        for f in manifest.files {
            guard let data = files[f.name], data.count == f.bytes,
                  Self.digest(data) == f.sha256 else { throw CatalogUpdateError.invalidFile(f.name) }
        }
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: folder) }
        for (name, bytes) in files { try bytes.write(to: folder.appendingPathComponent(name)) }
        return try CatalogLoader.load(directory: folder)
    }
    public static func bundled(directory: URL) throws -> Self {
        let manifest = try CatalogManifest.parse(Data(contentsOf: directory.appendingPathComponent("catalog_manifest.json")))
        var files: [String: Data] = [:]
        for entry in manifest.files {
            let url = directory.appendingPathComponent(entry.name)
            guard try url.resourceValues(forKeys: [.fileSizeKey]).fileSize == entry.bytes else { throw CatalogUpdateError.invalidFile(entry.name) }
            files[entry.name] = try Data(contentsOf: url)
        }
        return Self(manifest: manifest, files: files)
    }
}

/// A single atomic envelope holds both snapshots. No profile data is stored here.
public struct CatalogUpdateState: Codable, Sendable {
    public let current: CatalogSnapshot
    public let previous: CatalogSnapshot?
    public let highestRelease: Int
    public init(current: CatalogSnapshot, previous: CatalogSnapshot? = nil, highestRelease: Int? = nil) {
        self.current = current; self.previous = previous
        self.highestRelease = max(current.manifest.release, highestRelease ?? 0)
    }
    public func installing(_ candidate: CatalogSnapshot, allowRetry: Bool = false) throws -> Self {
        guard candidate.manifest.release > current.manifest.release,
              allowRetry || candidate.manifest.release > highestRelease else { throw CatalogUpdateError.notNewer }
        return Self(current: candidate, previous: current, highestRelease: max(highestRelease, candidate.manifest.release))
    }
    public func rollingBack() throws -> Self {
        guard let previous, previous.manifest.release < current.manifest.release else { throw CatalogUpdateError.noRollback }
        return Self(current: previous, highestRelease: highestRelease)
    }
}

public struct CatalogUpdateStore: Sendable {
    public let directory: URL
    public var fileURL: URL { directory.appendingPathComponent("catalog-updates-v1.json") }
    public static let maxCacheBytes = 46 * 1024 * 1024
    public init(directory: URL) { self.directory = directory }
    public func read() throws -> CatalogUpdateState? {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return nil }
        guard let size = try fileURL.resourceValues(forKeys: [.fileSizeKey]).fileSize,
              size <= Self.maxCacheBytes else { throw CatalogUpdateError.oversized }
        return try JSONDecoder().decode(CatalogUpdateState.self, from: Data(contentsOf: fileURL))
    }
    public func save(_ state: CatalogUpdateState) throws {
        let data = try JSONEncoder().encode(state)
        guard data.count <= Self.maxCacheBytes else { throw CatalogUpdateError.oversized }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try data.write(to: fileURL, options: .atomic)
    }
    /// Validate every candidate before use. A corrupt downloaded release never
    /// prevents opening a valid previous or bundled dataset.
    public func startup(bundled: CatalogSnapshot) throws -> (state: CatalogUpdateState, catalog: PalmonCatalog, recovered: Bool) {
        do {
            if let cached = try read() {
                if cached.current.manifest.release >= bundled.manifest.release,
                   let catalog = try? cached.current.validatedCatalog() {
                    let old: CatalogSnapshot? = cached.previous.flatMap { (try? $0.validatedCatalog()) == nil ? nil : $0 }
                    let clean = CatalogUpdateState(current: cached.current, previous: old, highestRelease: cached.highestRelease)
                    return (clean, catalog, old == nil && cached.previous != nil)
                }
                if let previous = cached.previous, previous.manifest.release >= bundled.manifest.release,
                   let catalog = try? previous.validatedCatalog() {
                    return (CatalogUpdateState(current: previous, highestRelease: cached.highestRelease), catalog, true)
                }
                return (CatalogUpdateState(current: bundled, highestRelease: cached.highestRelease), try bundled.validatedCatalog(), true)
            }
        } catch {
            return (CatalogUpdateState(current: bundled), try bundled.validatedCatalog(), true)
        }
        return (CatalogUpdateState(current: bundled), try bundled.validatedCatalog(), false)
    }
}

/// Only the public repository's fixed HTTPS endpoint and the three known files.
/// An immutable source commit prevents mixing files from different releases.
private final class CatalogRedirectGuard: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

public struct CatalogUpdateClient: Sendable {
    public static let base = "https://raw.githubusercontent.com/Palmon-tools/palmon-calculator-tools/"
    public init() {}
    public func manifest() async throws -> CatalogManifest {
        let data = try await fetch(Self.base + "main/catalog_manifest.json", limit: CatalogManifest.maxManifestBytes)
        return try CatalogManifest.parse(data)
    }
    public func download(_ manifest: CatalogManifest) async throws -> CatalogSnapshot {
        try manifest.validate()
        var files: [String: Data] = [:]
        for entry in manifest.files {
            let data = try await fetch(Self.base + manifest.sourceCommit + "/" + entry.name, limit: entry.bytes)
            guard data.count == entry.bytes, CatalogSnapshot.digest(data) == entry.sha256 else { throw CatalogUpdateError.invalidFile(entry.name) }
            files[entry.name] = data
        }
        return CatalogSnapshot(manifest: manifest, files: files)
    }
    private func fetch(_ address: String, limit: Int) async throws -> Data {
        guard let url = URL(string: address) else { throw CatalogUpdateError.invalidResponse }
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 15
        config.timeoutIntervalForResource = 60
        config.urlCache = nil
        config.httpCookieStorage = nil
        let session = URLSession(configuration: config, delegate: CatalogRedirectGuard(), delegateQueue: nil)
        defer { session.invalidateAndCancel() }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let (bytes, response) = try await session.bytes(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200,
              http.url == url, http.expectedContentLength <= Int64(limit) else { throw CatalogUpdateError.invalidResponse }
        var data = Data()
        for try await byte in bytes {
            guard data.count < limit else { throw CatalogUpdateError.oversized }
            data.append(byte)
        }
        return data
    }
}
