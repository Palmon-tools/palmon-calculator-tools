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
    @State private var manager: ProfileManager?
    @State private var loadError: String?

    var body: some View {
        Group {
            if let manager {
                ProfileTabs(manager: manager)
            } else if let loadError {
                ContentUnavailableView {
                    Label("Catalog could not be loaded", systemImage: "exclamationmark.triangle")
                } description: { Text(verbatim: loadError) }
            } else {
                ProgressView("Loading offline data…")
            }
        }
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
    @State private var selection: AppTab = .home

    var body: some View {
        TabView(selection: $selection) {
            NavigationStack {
                if let session = manager.session {
                    HomeView(summary: manager.catalog.summary, loadError: nil, technologyModel: session.technology, buildingModel: session.buildings, fateModel: session.achievements, profileName: manager.library?.active?.name)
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
            NavigationStack { SettingsView(manager: manager) }
                .tabItem { Label("Settings", systemImage: "gearshape") }.tag(AppTab.settings)
        }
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
    let summary: CatalogSummary?
    let loadError: String?
    let technologyModel: TechnologyViewModel?
    let buildingModel: BuildingViewModel?
    let fateModel: FateViewModel?

    let profileName: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Your upgrade planning companion")
                        .font(.title2.bold())
                    Text("Research, buildings and achievements are available.")
                        .foregroundStyle(.secondary)
                }
                if let profileName { Label(profileName, systemImage: "person.crop.circle").font(.subheadline) }
                CatalogStatusView(summary: summary, loadError: loadError)
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(CalculatorTool.allCases) { tool in
                        NavigationLink(value: tool) {
                            ToolRow(tool: tool)
                                .padding(16)
                                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
                        }
                        .buttonStyle(.plain)
                    }
                }
                Label("No game account required", systemImage: "lock.shield")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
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

private struct CatalogStatusView: View {
    let summary: CatalogSummary?
    let loadError: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let summary {
                Label("Offline data ready", systemImage: "checkmark.circle.fill")
                    .font(.headline)
                    .foregroundStyle(.teal)
                VStack(alignment: .leading, spacing: 8) {
                    LabeledContent("Technologies", value: summary.technologyCount.formatted())
                    LabeledContent("Building types", value: summary.enabledBuildingTypeCount.formatted())
                    LabeledContent("Achievements", value: summary.fateCount.formatted())
                    if let version = summary.technologyVersion {
                        LabeledContent("Technology data version", value: version)
                    }
                }
                .font(.subheadline)
            } else if let loadError {
                Label("Catalog could not be loaded", systemImage: "exclamationmark.triangle")
                    .font(.headline)
                    .foregroundStyle(.orange)
                Text(loadError).font(.footnote).foregroundStyle(.secondary)
                    .textSelection(.enabled)
            } else {
                ProgressView("Loading offline data…")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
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
    @State private var confirmRollback = false
    var body: some View {
        List {
            Section("About") {
                LabeledContent("App version", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—")
                LabeledContent("Build", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "—")
                Text("Unofficial, noncommercial fan project. Not affiliated with the game publisher.")
                    .foregroundStyle(.secondary)
            }
            Section("Catalog updates") {
                LabeledContent("Catalog release", value: String(manager.updateState.current.manifest.release))
                if let version = manager.catalog.summary.technologyVersion {
                    LabeledContent("Technology data version", value: version)
                }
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
