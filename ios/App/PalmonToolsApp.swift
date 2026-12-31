import SwiftUI
import PalmonCore

@main
struct PalmonToolsApp: App {
    var body: some Scene {
        WindowGroup { RootView() }
    }
}

private enum AppTab: Hashable {
    case home, tools, profiles, settings
}

struct RootView: View {
    // Single persisted source of truth for the window and settings picker.
    @AppStorage(AppAppearance.preferenceKey) private var appearance = AppAppearance.system.rawValue
    @AppStorage(AppLanguage.preferenceKey) private var languagePreference = AppLanguage.system.rawValue
    @Environment(\.locale) private var systemLocale
    @State private var manager: ProfileManager?
    @State private var loadError: AppFailure?

    var body: some View {
        Group {
            if let manager {
                ProfileTabs(manager: manager, languagePreference: $languagePreference, appearance: $appearance)
            } else if let loadError {
                ContentUnavailableView {
                    Label("Catalog could not be loaded", systemImage: "exclamationmark.triangle")
                } description: { Text(verbatim: loadError.message) }
            } else {
                ProgressView("Loading offline data…")
            }
        }
        .environment(\.locale, AppLanguage.resolve(languagePreference).locale(system: systemLocale))
        .tint(PalmonTheme.accent)
        .preferredColorScheme((AppAppearance(rawValue: appearance) ?? .system).scheme)
        .task {
            guard manager == nil, loadError == nil else { return }
            guard let resources = Bundle.main.resourceURL else { loadError = AppFailure(key: "error.appResources"); return }
            do {
                let folder = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true).appendingPathComponent("PalmonTools", isDirectory: true)
                let updateStore = CatalogUpdateStore(directory: folder)
                let loaded = try await Task.detached(priority: .userInitiated) {
                    let bundled = try CatalogSnapshot.bundled(directory: resources)
                    return try updateStore.startup(bundled: bundled)
                }.value
                let newManager = ProfileManager(catalog: loaded.catalog, updateState: loaded.state, updateStore: updateStore, recovered: loaded.recovered)
                manager = newManager
                if newManager.automaticUpdates { await newManager.checkForCatalogUpdate(manual: false) }
            } catch { loadError = AppFailure.classify(error) }
        }
    }
}

private struct ProfileTabs: View {
    @ObservedObject var manager: ProfileManager
    @Binding var languagePreference: String
    @Binding var appearance: String
    @State private var selection: AppTab = .home

    var body: some View {
        TabView(selection: $selection) {
            NavigationStack {
                if let session = manager.session {
                    HomeView(technologyModel: session.technology, buildingModel: session.buildings, fateModel: session.achievements, profileName: manager.library?.active?.name)
                } else {
                    ContentUnavailableView("Local profiles", systemImage: "person.crop.circle")
                }
            }
            .id(manager.session?.id)
            .tabItem { Label("Home", systemImage: "house") }.tag(AppTab.home)

            NavigationStack {
                if let session = manager.session {
                    ToolListView(technologyModel: session.technology, buildingModel: session.buildings, fateModel: session.achievements)
                } else {
                    ContentUnavailableView("Local profiles", systemImage: "person.crop.circle")
                }
            }
            .id(manager.session?.id)
            .tabItem { Label("Tools", systemImage: "square.grid.2x2") }.tag(AppTab.tools)

            NavigationStack { ProfilesView(manager: manager) }
                .tabItem { Label("Profiles", systemImage: "person.crop.circle") }.tag(AppTab.profiles)
            NavigationStack { SettingsView(manager: manager, languagePreference: $languagePreference, appearance: $appearance) }
                .tabItem { Label("Settings", systemImage: "gearshape") }.tag(AppTab.settings)
        }
        .id(languagePreference)
        .onAppear { if manager.session == nil { selection = .profiles } }
    }
}

private extension CalculatorTool {
    var title: LocalizedStringKey {
        switch self {
        case .technology: "Technology"
        case .buildings: "Buildings"
        case .achievements: "Achievements"
        }
    }

    var description: LocalizedStringKey {
        switch self {
        case .technology: "Research costs and upgrade times"
        case .buildings: "Building levels, targets and resources"
        case .achievements: "Fate stages, costs and bonuses"
        }
    }

    var symbol: String {
        switch self {
        case .technology: "flask"
        case .buildings: "building.2"
        case .achievements: "trophy"
        }
    }

    var accent: Color {
        switch self {
        case .technology: PalmonTheme.accent
        case .buildings: PalmonTheme.amber
        case .achievements: PalmonTheme.gold
        }
    }
}

private struct HomeView: View {
    @ObservedObject var technologyModel: TechnologyViewModel
    @ObservedObject var buildingModel: BuildingViewModel
    let fateModel: FateViewModel
    let profileName: String?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    // Only two cards: use an eager layout so every expansion is reflected in the
    // scroll view's content height. Keep the two-card arrangement on wide devices.
    private var dashboardLayout: AnyLayout {
        if horizontalSizeClass == .regular && !dynamicTypeSize.isAccessibilitySize {
            return AnyLayout(HStackLayout(alignment: .top, spacing: 16))
        }
        return AnyLayout(VStackLayout(alignment: .leading, spacing: 16))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .center, spacing: 10) {
                        Image(systemName: "leaf.fill")
                            .font(.title.weight(.semibold)).foregroundStyle(PalmonTheme.accent)
                            .accessibilityHidden(true)
                        Text("Palmon Tools").font(.system(.largeTitle, design: .serif, weight: .bold))
                            .foregroundStyle(PalmonTheme.ink)
                    }
                    if let profileName {
                        Label(profileName, systemImage: "person.crop.circle.fill")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(PalmonTheme.ink)
                            .padding(.horizontal, 12).padding(.vertical, 8)
                            .background(PalmonTheme.inset, in: Capsule())
                    }
                    Text("My progress").font(.title2.weight(.bold))
                        .foregroundStyle(PalmonTheme.ink)
                        .accessibilityAddTraits(.isHeader)
                }
                dashboardLayout {
                DashboardCard(
                    tool: .technology,
                    progress: technologyModel.snapshot?.upgradeProgress,
                    resources: technologyModel.snapshot?.grand.adjustedResources ?? [:],
                    seconds: technologyModel.snapshot?.grand.adjustedTimeSeconds,
                    scope: "Progress to maximum levels",
                    excludesSquad4: !technologyModel.progress.modifiers.squad4Active
                )
                DashboardCard(
                    tool: .buildings,
                    progress: buildingModel.snapshot?.upgradeProgress,
                    resources: buildingModel.snapshot?.grand.adjustedResources ?? [:],
                    seconds: buildingModel.snapshot.map { Double($0.grand.adjustedTimeSeconds) },
                    scope: "Progress to selected targets",
                    reachedTargets: buildingModel.snapshot.map { "\($0.reachedTargets.formatted(.number.locale(AppText.locale))) / \(buildingModel.calculator.instances.count.formatted(.number.locale(AppText.locale)))" }
                )
                }
                Text("Work times are summed, not calendar completion dates.")
                    .font(.footnote).foregroundStyle(.secondary)
                NavigationLink(value: CalculatorTool.achievements) {
                    ToolRow(tool: .achievements)
                        .palmonCard(accent: CalculatorTool.achievements.accent)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("home.achievements")
            }
            .frame(maxWidth: 1040, alignment: .leading)
            .padding()
            .frame(maxWidth: .infinity)
            // Deliberate scrollable end space, including on iOS 26's floating tab bar.
            // This is INSIDE the scroll content, not a spacer outside the viewport.
            .padding(.bottom, 88)
        }
        .background(PalmonTheme.canvas.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .navigationBar)
        .navigationDestination(for: CalculatorTool.self) { ToolDestination(tool: $0, technologyModel: technologyModel, buildingModel: buildingModel, fateModel: fateModel).toolbar(.visible, for: .navigationBar) }
    }
}

private struct DashboardCard: View {
    let tool: CalculatorTool
    let progress: UpgradeProgress?
    let resources: ResourceAmounts
    let seconds: Double?
    let scope: LocalizedStringKey
    var excludesSquad4 = false
    var reachedTargets: String? = nil
    @State private var showAllResources = false

    init(tool: CalculatorTool, progress: UpgradeProgress?, resources: ResourceAmounts, seconds: Double?,
         scope: LocalizedStringKey, excludesSquad4: Bool = false, reachedTargets: String? = nil) {
        self.tool = tool
        self.progress = progress
        self.resources = resources
        self.seconds = seconds
        self.scope = scope
        self.excludesSquad4 = excludesSquad4
        self.reachedTargets = reachedTargets
    }

    private var resourceKeys: [String] {
        let priority = ["Gold", "Lumber", "Steel", "Electricity"]
        let nonzero = resources.keys.filter { resources[$0, default: 0] > 0 }
        return priority.filter { nonzero.contains($0) } + nonzero.filter { !priority.contains($0) }.sorted()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            NavigationLink(value: tool) {
                HStack(spacing: 12) {
                    ToolArtwork(tool: tool, size: 64)
                    Text(tool.title).font(.system(.title2, design: .serif, weight: .bold)).foregroundStyle(PalmonTheme.ink)
                    Spacer(minLength: 4)
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary).accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if let progress, let seconds {
                Text(scope).font(.caption).foregroundStyle(.secondary)
                if let fraction = progress.fractionCompleted, let display = progress.displayFraction {
                    VStack(alignment: .leading, spacing: 6) {
                        AdaptiveValueRow {
                            Text(display.formatted(.percent.precision(.fractionLength(0...1)).locale(AppText.locale)))
                                .font(.system(.title, design: .rounded, weight: .bold)).monospacedDigit()
                                .foregroundStyle(tool.accent)
                        } trailing: {
                            Text(verbatim: "\(progress.completed.formatted(.number.locale(AppText.locale))) / \(progress.total.formatted(.number.locale(AppText.locale)))")
                                .font(.caption).foregroundStyle(.secondary).monospacedDigit()
                        }
                        PalmonProgressBar(fraction: fraction, accent: tool.accent)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(Text(scope))
                    .accessibilityValue(Text(verbatim: display.formatted(.percent.precision(.fractionLength(0...1)).locale(AppText.locale)) + ", " + progress.completed.formatted(.number.locale(AppText.locale)) + " / " + progress.total.formatted(.number.locale(AppText.locale))))
                } else {
                    Text("No upgrades planned").font(.subheadline).foregroundStyle(.secondary)
                }
                LabeledContent("Remaining upgrades", value: progress.remaining.formatted(.number.locale(AppText.locale)))
                    .font(.subheadline)
                if let reachedTargets, progress.total > 0 {
                    LabeledContent("Targets reached", value: reachedTargets).font(.subheadline)
                }
                LabeledContent(tool == .technology ? LocalizedStringKey("Research work time") : LocalizedStringKey("Building work time")) {
                    DurationAmountText(seconds: seconds)
                }.font(.subheadline)
                if excludesSquad4 {
                    Text("Squad 4 is excluded from overall totals.").font(.caption).foregroundStyle(.secondary)
                }
                Divider()
                Text("Remaining resources").font(.subheadline.weight(.semibold))
                if resourceKeys.isEmpty {
                    Text("No remaining resources").font(.subheadline).foregroundStyle(.secondary)
                } else {
                    ForEach(Array(resourceKeys.prefix(showAllResources ? resourceKeys.count : 4)), id: \.self) { key in
                        AdaptiveValueRow {
                            ResourceLabel(key: tool == .buildings && key == "resource_42" ? "Pharaoh Coin" : key)
                        } trailing: {
                            ResourceAmountText(amount: resources[key, default: 0])
                                .foregroundStyle(.secondary)
                        }.font(.subheadline)
                    }
                    if resourceKeys.count > 4 {
                        Button {
                            showAllResources.toggle()
                        } label: {
                            HStack {
                                Text(showAllResources ? LocalizedStringKey("Show fewer resources") : LocalizedStringKey("Show all resources"))
                                Spacer()
                                Image(systemName: showAllResources ? "chevron.up" : "chevron.down")
                                    .font(.caption.weight(.semibold))
                                    .accessibilityHidden(true)
                            }
                            .font(.subheadline)
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                        }.buttonStyle(.plain).foregroundStyle(tool.accent)
                            .accessibilityIdentifier("home.resources.\(tool.rawValue)")
                    }
                }
            } else {
                Label("Progress unavailable", systemImage: "exclamationmark.triangle")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .palmonCard(accent: tool.accent)
    }
}

private struct ToolArtwork: View {
    let tool: CalculatorTool
    let size: CGFloat
    private var asset: String {
        switch tool { case .technology: "technology"; case .buildings: "buildings"; case .achievements: "achievements" }
    }
    var body: some View {
        CatalogIcon(folder: "DesignArt", asset: asset, size: size, fallback: tool.symbol)
    }
}

private struct ToolRow: View {
    let tool: CalculatorTool

    var body: some View {
        HStack(spacing: 14) {
            ToolArtwork(tool: tool, size: 64)
            VStack(alignment: .leading, spacing: 4) {
                Text(tool.title).font(.system(.title2, design: .serif, weight: .bold)).foregroundStyle(PalmonTheme.ink)
                Text(tool.description).font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
    }
}

private struct ToolListView: View {
    let technologyModel: TechnologyViewModel?
    let buildingModel: BuildingViewModel?
    let fateModel: FateViewModel?
    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                ForEach(CalculatorTool.allCases) { tool in
                    NavigationLink(value: tool) {
                        ToolRow(tool: tool).palmonCard(accent: tool.accent)
                    }.buttonStyle(.plain)
                }
            }.padding().frame(maxWidth: 760).frame(maxWidth: .infinity)
        }
        .palmonPage()
        .navigationTitle("Tools")
        .navigationDestination(for: CalculatorTool.self) { ToolDestination(tool: $0, technologyModel: technologyModel, buildingModel: buildingModel, fateModel: fateModel).toolbar(.visible, for: .navigationBar) }
    }
}

private struct ToolDestination: View {
    let tool: CalculatorTool
    let technologyModel: TechnologyViewModel?
    let buildingModel: BuildingViewModel?
    let fateModel: FateViewModel?
    var body: some View {
        if tool == .technology, let technologyModel {
            TechnologyCalculatorView(model: technologyModel)
        } else if tool == .buildings, let buildingModel, let technologyModel {
            BuildingCalculatorView(model: buildingModel, tech: technologyModel)
        } else if tool == .achievements, let fateModel {
            FateCalculatorView(model: fateModel)
        } else {
            ToolDetailView(tool: tool)
        }
    }
}

private struct ToolDetailView: View {
    let tool: CalculatorTool
    var body: some View {
        ContentUnavailableView {
            Label(tool.title, systemImage: tool.symbol)
        } description: {
            Text("This calculator is being prepared. No results are generated in this preview.")
        }
        .navigationTitle(tool.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct SettingsView: View {
    @ObservedObject var manager: ProfileManager
    @Binding var languagePreference: String
    @Binding var appearance: String
    @State private var confirmRollback = false
    @Environment(\.locale) private var locale

    private func legalURL(_ page: String) -> URL? {
        let language = AppLanguage.resolve(languagePreference).locale(system: locale)
        let anchor = language.language.languageCode?.identifier == "de" ? "de" : "en"
        return URL(string: "https://palmon-tools.github.io/palmon-calculator-tools/\(page)#\(anchor)")
    }
    var body: some View {
        List {
            Section("Appearance") {
                Picker("Appearance", selection: Binding(
                    get: { (AppAppearance(rawValue: appearance) ?? .system).rawValue },
                    set: { appearance = $0 }
                )) {
                    ForEach(AppAppearance.allCases, id: \.rawValue) { option in
                        Text(option.label).tag(option.rawValue)
                    }
                }
            }.palmonRows()
            Section("About") {
                LabeledContent("App version", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—")
                LabeledContent("Build", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "—")
                Text("Independent, noncommercial community project. Not affiliated with or endorsed by the game publisher.")
                    .foregroundStyle(.secondary)
                if let supportURL = URL(string: "mailto:kontakt.yutiforge@gmail.com") {
                    LabeledContent {
                        Link(destination: supportURL) { Text(verbatim: "kontakt.yutiforge@gmail.com") }
                    } label: { Text("Support") }
                }
            }.palmonRows()
            Section("Legal information") {
                if let url = legalURL("privacy.html") {
                    Link(destination: url) { Label("Privacy", systemImage: "hand.raised") }
                }
                if let url = legalURL("impressum.html") {
                    Link(destination: url) { Label("Legal notice", systemImage: "doc.text") }
                }
                Text("Legal texts are available in German and English. Internet connection required.")
                    .font(.caption).foregroundStyle(.secondary)
            }.palmonRows()
            Section("Language") {
                Picker("App language", selection: Binding(
                    get: { AppLanguage.resolve(languagePreference).rawValue },
                    set: { languagePreference = $0 }
                )) {
                    ForEach(AppLanguage.allCases, id: \.rawValue) { language in
                        if language == .system { Text("System language").tag(language.rawValue) }
                        else { Text(verbatim: language.nativeName).tag(language.rawValue) }
                    }
                }
                Text("Language changes immediately for all profiles. Number formatting follows your device region.")
                    .font(.caption).foregroundStyle(.secondary)
            }.palmonRows()
            Section("Catalog updates") {
                LabeledContent("Catalog release", value: String(manager.updateState.current.manifest.release))
                Toggle("Automatic catalog updates", isOn: $manager.automaticUpdates)
                Button("Check for updates", systemImage: "arrow.clockwise") {
                    Task { await manager.checkForCatalogUpdate(manual: true) }
                }.disabled(manager.updateBusy)
                if manager.updateBusy { ProgressView("Checking catalog…") }
                if let status = manager.updateStatus { Text(status).font(.footnote).foregroundStyle(.secondary) }
                if let error = manager.updateError {
                    Text(verbatim: error.message).font(.footnote).foregroundStyle(PalmonTheme.amber).textSelection(.enabled)
                }
                if let previous = manager.updateState.previous, previous.manifest.release < manager.updateState.current.manifest.release {
                    Button("Restore previous catalog", role: .destructive) { confirmRollback = true }
                        .disabled(manager.updateBusy)
                }
                Text("Updates download public catalog data only. Your profiles stay on this device.").font(.caption).foregroundStyle(.secondary)
            }.palmonRows()
            Section("Offline data ready") {
                let summary = manager.catalog.summary
                LabeledContent("Technologies", value: summary.technologyCount.formatted(.number.locale(AppText.locale)))
                LabeledContent("Building types", value: summary.enabledBuildingTypeCount.formatted(.number.locale(AppText.locale)))
                LabeledContent("Building slots", value: summary.buildingInstanceCount.formatted(.number.locale(AppText.locale)))
                LabeledContent("Achievements", value: summary.fateCount.formatted(.number.locale(AppText.locale)))
                if let version = summary.technologyVersion {
                    LabeledContent("Technology data version", value: version)
                }
            }.palmonRows()
            Section("Game names") {
                Text("Game names use the supplied game translation file. Missing names use its fallbacks; resource labels may be provisional. Original names remain available for comparison.").foregroundStyle(.secondary)
            }.palmonRows()
            Section("Privacy") {
                Text("This preview does not use a game account, analytics or a backend.")
            }.palmonRows()
        }
        .palmonPage()
        .navigationTitle("Settings")
        .confirmationDialog("Restore previous catalog?", isPresented: $confirmRollback, titleVisibility: .visible) {
            Button("Restore previous catalog", role: .destructive) { manager.rollbackCatalog() }
            Button("Cancel", role: .cancel) {}
        } message: { Text("The previous validated catalog replaces the current one only if all profiles remain compatible.") }
    }
}
