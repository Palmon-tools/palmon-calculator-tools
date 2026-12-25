import SwiftUI
import PalmonCore

@main
struct PalmonToolsApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
                .tint(.teal)
        }
    }
}

private enum AppTab: Hashable {
    case home, tools, profiles, settings
}

struct RootView: View {
    @AppStorage(AppLanguage.preferenceKey) private var languagePreference = AppLanguage.system.rawValue
    @Environment(\.locale) private var systemLocale
    @State private var manager: ProfileManager?
    @State private var loadError: String?

    var body: some View {
        Group {
            if let manager {
                ProfileTabs(manager: manager, languagePreference: $languagePreference)
            } else if let loadError {
                ContentUnavailableView {
                    Label("Catalog could not be loaded", systemImage: "exclamationmark.triangle")
                } description: { Text(verbatim: loadError) }
            } else {
                ProgressView("Loading offline data…")
            }
        }
        .environment(\.locale, AppLanguage.resolve(languagePreference).locale(system: systemLocale))
        .task {
            guard manager == nil, loadError == nil else { return }
            guard let resources = Bundle.main.resourceURL else { loadError = "App resources unavailable"; return }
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
            } catch { loadError = error.localizedDescription }
        }
    }
}

private struct ProfileTabs: View {
    @ObservedObject var manager: ProfileManager
    @Binding var languagePreference: String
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
            NavigationStack { SettingsView(manager: manager, languagePreference: $languagePreference) }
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
        case .technology: .teal
        case .buildings: .orange
        case .achievements: .purple
        }
    }
}

private struct HomeView: View {
    @ObservedObject var technologyModel: TechnologyViewModel
    @ObservedObject var buildingModel: BuildingViewModel
    let fateModel: FateViewModel
    let profileName: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("My progress").font(.title2.bold())
                    if let profileName {
                        Label(profileName, systemImage: "person.crop.circle")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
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
                    reachedTargets: buildingModel.snapshot.map { "\($0.reachedTargets.formatted()) / \(buildingModel.calculator.instances.count.formatted())" }
                )
                Text("Work times are summed, not calendar completion dates.")
                    .font(.footnote).foregroundStyle(.secondary)
                NavigationLink(value: CalculatorTool.achievements) {
                    ToolRow(tool: .achievements)
                        .padding(16)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)
            }
            .frame(maxWidth: 620, alignment: .leading)
            .padding()
            .frame(maxWidth: .infinity)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("Palmon Tools")
        .navigationDestination(for: CalculatorTool.self) { ToolDestination(tool: $0, technologyModel: technologyModel, buildingModel: buildingModel, fateModel: fateModel) }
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
                    Image(systemName: tool.symbol)
                        .font(.title2)
                        .foregroundStyle(tool.accent)
                        .frame(width: 40, height: 40)
                        .background(tool.accent.opacity(0.13), in: RoundedRectangle(cornerRadius: 12))
                        .accessibilityHidden(true)
                    Text(tool.title).font(.headline)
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
                        HStack(alignment: .firstTextBaseline) {
                            Text(display.formatted(.percent.precision(.fractionLength(0...1))))
                                .font(.title2.weight(.semibold)).monospacedDigit()
                                .foregroundStyle(tool.accent)
                            Spacer()
                            Text(verbatim: "\(progress.completed.formatted()) / \(progress.total.formatted())")
                                .font(.caption).foregroundStyle(.secondary).monospacedDigit()
                        }
                        ProgressView(value: fraction).tint(tool.accent).accessibilityHidden(true)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(Text(scope))
                    .accessibilityValue(Text(verbatim: display.formatted(.percent.precision(.fractionLength(0...1))) + ", " + progress.completed.formatted() + " / " + progress.total.formatted()))
                } else {
                    Text("No upgrades planned").font(.subheadline).foregroundStyle(.secondary)
                }
                LabeledContent("Remaining upgrades", value: progress.remaining.formatted())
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
                        LabeledContent {
                            ResourceAmountText(amount: resources[key, default: 0])
                        } label: {
                            Text(verbatim: GameText.name(tool == .buildings && key == "resource_42" ? "Pharaoh Coin" : key))
                        }.font(.subheadline)
                    }
                    if resourceKeys.count > 4 {
                        Button {
                            withAnimation(.easeInOut(duration: 0.18)) { showAllResources.toggle() }
                        } label: {
                            HStack {
                                Text(showAllResources ? LocalizedStringKey("Show fewer resources") : LocalizedStringKey("Show all resources"))
                                Spacer()
                                Image(systemName: showAllResources ? "chevron.up" : "chevron.down")
                                    .font(.caption.weight(.semibold))
                            }
                            .font(.subheadline)
                        }.buttonStyle(.plain).foregroundStyle(tool.accent)
                    }
                }
            } else {
                Label("Progress unavailable", systemImage: "exclamationmark.triangle")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}

private struct ToolRow: View {
    let tool: CalculatorTool

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: tool.symbol)
                .font(.title2)
                .foregroundStyle(tool.accent)
                .frame(width: 42, height: 42)
                .background(tool.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(tool.title).font(.headline)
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
        List(CalculatorTool.allCases) { tool in
            NavigationLink(value: tool) {
                Label {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(tool.title).font(.headline)
                        Text(tool.description).font(.subheadline).foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: tool.symbol).foregroundStyle(tool.accent)
                }
            }
        }
        .navigationTitle("Tools")
        .navigationDestination(for: CalculatorTool.self) { ToolDestination(tool: $0, technologyModel: technologyModel, buildingModel: buildingModel, fateModel: fateModel) }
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
    @State private var confirmRollback = false
    var body: some View {
        List {
            Section("About") {
                LabeledContent("App version", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—")
                LabeledContent("Build", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "—")
                Text("Unofficial, noncommercial fan project. Not affiliated with the game publisher.")
                    .foregroundStyle(.secondary)
            }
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
            }
            Section("Catalog updates") {
                LabeledContent("Catalog release", value: String(manager.updateState.current.manifest.release))
                Toggle("Automatic catalog updates", isOn: $manager.automaticUpdates)
                Button("Check for updates", systemImage: "arrow.clockwise") {
                    Task { await manager.checkForCatalogUpdate(manual: true) }
                }.disabled(manager.updateBusy)
                if manager.updateBusy { ProgressView("Checking catalog…") }
                if let status = manager.updateStatus { Text(status).font(.footnote).foregroundStyle(.secondary) }
                if let error = manager.updateError {
                    Text(verbatim: error).font(.footnote).foregroundStyle(.orange).textSelection(.enabled)
                }
                if let previous = manager.updateState.previous, previous.manifest.release < manager.updateState.current.manifest.release {
                    Button("Restore previous catalog", role: .destructive) { confirmRollback = true }
                        .disabled(manager.updateBusy)
                }
                Text("Updates download public catalog data only. Your profiles stay on this device.").font(.caption).foregroundStyle(.secondary)
            }
            Section("Offline data ready") {
                let summary = manager.catalog.summary
                LabeledContent("Technologies", value: summary.technologyCount.formatted())
                LabeledContent("Building types", value: summary.enabledBuildingTypeCount.formatted())
                LabeledContent("Building slots", value: summary.buildingInstanceCount.formatted())
                LabeledContent("Achievements", value: summary.fateCount.formatted())
                if let version = summary.technologyVersion {
                    LabeledContent("Technology data version", value: version)
                }
            }
            Section("Game names") {
                Text("Game names use the supplied game translation file. Missing names use its fallbacks; resource labels may be provisional. Original names remain available for comparison.").foregroundStyle(.secondary)
            }
            Section("Privacy") {
                Text("This preview does not use a game account, analytics or a backend.")
            }
        }
        .navigationTitle("Settings")
        .confirmationDialog("Restore previous catalog?", isPresented: $confirmRollback, titleVisibility: .visible) {
            Button("Restore previous catalog", role: .destructive) { manager.rollbackCatalog() }
            Button("Cancel", role: .cancel) {}
        } message: { Text("The previous validated catalog replaces the current one only if all profiles remain compatible.") }
    }
}
