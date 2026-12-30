import SwiftUI
import UIKit
import PalmonCore

// A single adaptive palette shared by the dashboard, calculators and settings.
enum PalmonTheme {
    static func color(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            let rgb = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((rgb >> 16) & 255) / 255,
                           green: CGFloat((rgb >> 8) & 255) / 255,
                           blue: CGFloat(rgb & 255) / 255, alpha: 1)
        })
    }
    static let canvas = color(0xF2F5F5, 0x091C2A)
    static let surface = color(0xFFFFFF, 0x142C3B)
    static let inset = color(0xE8F0F0, 0x203D4C)
    static let ink = color(0x152D3E, 0xF4F7F9)
    static let muted = color(0x495C67, 0xB8CCD7)
    static let line = color(0xC5D4D9, 0x375364)
    static let accent = color(0x007A70, 0x74E4C9)
    static let amber = color(0x9B5900, 0xFFC47B)
    static let gold = color(0x895D00, 0xF5D17A)
    static let violet = color(0x7450A3, 0xD6B2FF)
    static let blue = color(0x286D94, 0x91CEFF)
    static let success = color(0x166534, 0x86EFAC)
}

enum AppAppearance: String, CaseIterable {
    case system, light, dark
    static let preferenceKey = "palmon.appearance"
    var scheme: ColorScheme? {
        switch self { case .system: nil; case .light: .light; case .dark: .dark }
    }
    var label: LocalizedStringKey {
        switch self { case .system: "System appearance"; case .light: "Daylight"; case .dark: "Midnight" }
    }
}

extension View {
    func palmonCard(accent: Color = PalmonTheme.line) -> some View {
        self.padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(PalmonTheme.surface, in: RoundedRectangle(cornerRadius: 20))
            .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(accent.opacity(0.45), lineWidth: 1) }
    }
    // Keep native controls and scrolling semantics, but replace the generic gray page canvas.
    func palmonPage() -> some View {
        self.scrollContentBackground(.hidden)
            .background(PalmonTheme.canvas.ignoresSafeArea())
    }
    func palmonRows() -> some View {
        self.listRowBackground(PalmonTheme.surface)
    }
}

/// Keep standard rows compact; give values their own line at accessibility text sizes.
struct AdaptiveValueRow<Leading: View, Trailing: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let leading: Leading
    let trailing: Trailing

    init(@ViewBuilder leading: () -> Leading, @ViewBuilder trailing: () -> Trailing) {
        self.leading = leading()
        self.trailing = trailing()
    }

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
        layout {
            leading
            if !dynamicTypeSize.isAccessibilitySize { Spacer(minLength: 8) }
            trailing
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct ResourceBreakdownRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let key: String
    let raw: Int64
    let net: Int64

    var body: some View {
        AdaptiveValueRow {
            ResourceLabel(key: key)
        } trailing: {
            VStack(alignment: dynamicTypeSize.isAccessibilitySize ? .leading : .trailing) {
                ResourceAmountText(amount: net)
                if raw != net {
                    let layout = dynamicTypeSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
                        : AnyLayout(HStackLayout(spacing: 4))
                    layout {
                        Text("Raw")
                        ResourceAmountText(amount: raw)
                    }.font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }
}

/// Canonical resource keys remain independent of localization and the presentation artwork.
struct ResourceLabel: View {
    let key: String
    private var displayKey: String { key == "resource_42" ? "Pharaoh Coin" : key }
    private var asset: String? {
        switch displayKey {
        case "Gold": "gold"
        case "Lumber": "lumber"
        case "Steel": "steel"
        case "Electricity": "electricity"
        case "Pharaoh Coin": "pharaoh-coin"
        case "Mastery Sigil": "mastery-sigil"
        case "TriumphBadge": "triumph-badge"
        case "Electric Totem Essence": "electric-totem"
        case "Earth Totem Essence": "earth-totem"
        case "Fire Totem Essence": "fire-totem"
        case "Water Totem Essence": "water-totem"
        default: nil
        }
    }
    private var style: (String, Color) {
        switch displayKey {
        case "Gold", "Pharaoh Coin": ("circle.hexagongrid.fill", PalmonTheme.gold)
        case "Lumber": ("tree.fill", PalmonTheme.accent)
        case "Steel": ("cube.fill", PalmonTheme.blue)
        case "Electricity", "Electric Totem Essence": ("bolt.fill", PalmonTheme.amber)
        case "Earth Totem Essence": ("mountain.2.fill", PalmonTheme.amber)
        case "Fire Totem Essence": ("flame.fill", PalmonTheme.amber)
        case "Water Totem Essence": ("drop.fill", PalmonTheme.blue)
        default: ("seal.fill", PalmonTheme.violet)
        }
    }
    var body: some View {
        HStack(spacing: 8) {
            Group {
                if let asset, let url = Bundle.main.url(forResource: asset, withExtension: "png", subdirectory: "ResourceArt"),
                   let image = CatalogImageCache.image(at: url) {
                    Image(uiImage: image).resizable().scaledToFit()
                        .frame(width: 24, height: 24)
                        .clipShape(RoundedRectangle(cornerRadius: 5))
                } else {
                    Image(systemName: style.0).font(.subheadline.weight(.semibold))
                        .foregroundStyle(style.1).frame(width: 24, height: 24)
                        .background(style.1.opacity(0.10), in: RoundedRectangle(cornerRadius: 7))
                }
            }.accessibilityHidden(true)
            Text(verbatim: GameText.name(displayKey))
        }
    }
}

struct PalmonProgressBar: View {
    let fraction: Double
    let accent: Color
    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(PalmonTheme.inset)
                Capsule().fill(LinearGradient(colors: [accent.opacity(0.7), accent], startPoint: .leading, endPoint: .trailing))
                    .frame(width: proxy.size.width * CGFloat(min(1, max(0, fraction))))
            }
        }.frame(height: 10).accessibilityHidden(true)
    }
}

/// Explicit app language for non-SwiftUI strings (game catalog names and search).
/// The system option preserves iOS's normal bundle localization.
enum AppText {
    static var language: AppLanguage {
        AppLanguage.resolve(UserDefaults.standard.string(forKey: AppLanguage.preferenceKey))
    }
    static var locale: Locale { language.locale(system: .current) }
    static var bundle: Bundle {
        let choice = language
        guard choice != .system,
              let path = Bundle.main.path(forResource: choice.rawValue, ofType: "lproj"),
              let selected = Bundle(path: path) else { return .main }
        return selected
    }
    static func string(_ key: String, fallback: String? = nil) -> String {
        bundle.localizedString(forKey: key, value: fallback ?? key, table: nil)
    }
    /// Keep source title names discoverable; localize the event qualification separately.
    static func title(_ names: String, condition: String? = nil) -> String {
        let translated = names.components(separatedBy: " / ").map { GameText.name($0) }.joined(separator: " / ")
        return condition.map { translated + " (" + string($0) + ")" } ?? translated
    }
}

extension AppFailure {
    var message: String { rendered { AppText.string($0) } }
}

// Presentation only: canonical source names and all calculation/persistence IDs remain unchanged.
enum GameText {
    static func name(_ source: String, key: String? = nil) -> String {
        let fallback = AppText.string("game." + source, fallback: source)
        guard let key else { return fallback }
        return AppText.string("game.id." + key, fallback: fallback)
    }

    static func matches(_ source: String, _ query: String, key: String? = nil) -> Bool {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return q.isEmpty || source.localizedCaseInsensitiveContains(q) || name(source, key: key).localizedCaseInsensitiveContains(q)
    }
}

private enum CatalogImageCache {
    static let images: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 96
        cache.totalCostLimit = 16 * 1024 * 1024
        return cache
    }()
    static func image(at url: URL) -> UIImage? {
        let key = url.path as NSString
        if let image = images.object(forKey: key) { return image }
        guard let image = UIImage(contentsOfFile: url.path) else { return nil }
        let cost = image.cgImage.map { $0.height * $0.bytesPerRow } ?? 0
        images.setObject(image, forKey: key, cost: cost)
        return image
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
               let uiImage = CatalogImageCache.image(at: url) {
                Image(uiImage: uiImage).resizable().scaledToFit()
            } else {
                Image(systemName: fallback).resizable().scaledToFit().padding(10).foregroundStyle(.secondary)
            }
        }
        .frame(width: size, height: size)
        .background(PalmonTheme.inset, in: RoundedRectangle(cornerRadius: size * 0.22))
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

/// A separate information button leaves the original field behavior and bindings intact.
struct InputHelpRow<Content: View>: View {
    let title: LocalizedStringKey
    let topic: InputHelpTopic
    let content: Content
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var showing = false
    init(_ title: LocalizedStringKey, topic: InputHelpTopic, @ViewBuilder content: () -> Content) {
        self.title = title; self.topic = topic; self.content = content()
    }
    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(spacing: 8))
        layout {
            content.frame(maxWidth: .infinity, alignment: .leading)
            Button { showing = true } label: {
                Image(systemName: "info.circle")
                    .font(.body)
                    .foregroundStyle(PalmonTheme.accent)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(Text("Input help"))
            .accessibilityHint(Text(title))
        }
        .sheet(isPresented: $showing) {
            InputHelpSheet(title: title, topic: topic)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }
}

private struct InputHelpSheet: View {
    @Environment(\.dismiss) private var dismiss
    let title: LocalizedStringKey
    let topic: InputHelpTopic

    private var screenshots: [UIImage] {
        guard let mapURL = Bundle.main.url(forResource: "topics", withExtension: "json", subdirectory: "help_screenshots"),
              let data = try? Data(contentsOf: mapURL),
              let map = try? JSONDecoder().decode([String: [String]].self, from: data) else { return [] }
        return (map[topic.rawValue] ?? []).compactMap { filename in
            guard let url = Bundle.main.url(forResource: filename, withExtension: nil, subdirectory: "help_screenshots") else { return nil }
            return UIImage(contentsOfFile: url.path)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(title).font(.title2.weight(.bold)).foregroundStyle(PalmonTheme.ink)
                    Text(LocalizedStringKey(topic.localizationKey))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                    let examples = screenshots
                    if !examples.isEmpty {
                        Text("Game screenshot").font(.headline)
                        Text("Screenshot language may differ from the app.").font(.caption).foregroundStyle(.secondary)
                        ForEach(Array(examples.enumerated()), id: \.offset) { _, image in
                            Image(uiImage: image)
                                .resizable().scaledToFit()
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                .accessibilityLabel(Text("Game screenshot"))
                        }
                    }
                    if topic != .currentResearch && topic != .currentBuilding && topic != .targetBuilding && topic != .currentFate {
                        Text("Help is based on the web calculator. Exact game menu paths may vary.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }
                .padding()
                .frame(maxWidth: 620, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .palmonPage()
            .navigationTitle("Input help")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}
