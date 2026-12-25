import SwiftUI
import UIKit

// Presentation only: canonical source names and all calculation/persistence IDs remain unchanged.
enum GameText {
    static func name(_ source: String, key: String? = nil) -> String {
        let fallback = NSLocalizedString("game." + source, tableName: nil, bundle: .main, value: source, comment: "Catalog display name")
        guard let key else { return fallback }
        return NSLocalizedString("game.id." + key, tableName: nil, bundle: .main, value: fallback, comment: "Game-provided identifier")
    }

    static func matches(_ source: String, _ query: String, key: String? = nil) -> Bool {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return q.isEmpty || source.localizedCaseInsensitiveContains(q) || name(source, key: key).localizedCaseInsensitiveContains(q)
    }
}

struct CatalogIcon: View {
    let folder: String
    let asset: String
    var size: CGFloat = 44
    var fallback: String = "photo"

    var body: some View {
        let basename = (asset as NSString).lastPathComponent
        Group {
            if let url = Bundle.main.url(forResource: basename, withExtension: "png", subdirectory: folder),
               let uiImage = UIImage(contentsOfFile: url.path) {
                Image(uiImage: uiImage).resizable().scaledToFit()
            } else {
                Image(systemName: fallback).resizable().scaledToFit().padding(10).foregroundStyle(.secondary)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

struct CatalogHeading: View {
    let name: String
    let key: String
    let folder: String
    let asset: String
    var fallback: String = "photo"

    var body: some View {
        HStack(spacing: 12) {
            CatalogIcon(folder: folder, asset: asset, size: 64, fallback: fallback)
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: GameText.name(name, key: key)).font(.headline)
                if GameText.name(name, key: key) != name {
                    Text(verbatim: name).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }
}
