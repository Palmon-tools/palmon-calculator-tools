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
    @State private var selection: AppTab = .home
    @State private var catalog: PalmonCatalog?
    @State private var technologyModel: TechnologyViewModel?
    @State private var buildingModel: BuildingViewModel?
    @State private var fateModel: FateViewModel?
    @State private var loadError: String?

    var body: some View {
        TabView(selection: $selection) {
            NavigationStack {
                HomeView(summary: catalog?.summary, loadError: loadError, technologyModel: technologyModel, buildingModel: buildingModel, fateModel: fateModel)
            }
            .tabItem { Label("Home", systemImage: "house") }
            .tag(AppTab.home)

            NavigationStack {
                ToolListView(technologyModel: technologyModel, buildingModel: buildingModel, fateModel: fateModel)
            }
            .tabItem { Label("Tools", systemImage: "square.grid.2x2") }
            .tag(AppTab.tools)

            NavigationStack {
                ProfilesView()
            }
            .tabItem { Label("Profiles", systemImage: "person.crop.circle") }
            .tag(AppTab.profiles)

            NavigationStack {
                SettingsView()
            }
            .tabItem { Label("Settings", systemImage: "gearshape") }
            .tag(AppTab.settings)
        }
        .task {
            guard catalog == nil, loadError == nil else { return }
            guard let resources = Bundle.main.resourceURL else {
                loadError = "App resources unavailable"
                return
            }
            do {
                let loaded = try await Task.detached(priority: .userInitiated) {
                    try CatalogLoader.load(directory: resources)
                }.value
                catalog = loaded
                let tech = TechnologyViewModel(catalog: loaded.technology)
                technologyModel = tech
                buildingModel = BuildingViewModel(instances: loaded.buildingInstances, technologyLevels: tech.progress.levels)
                fateModel = FateViewModel(catalog: loaded.fates)
            } catch {
                loadError = error.localizedDescription
            }
        }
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

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Your upgrade planning companion")
                        .font(.title2.bold())
                    Text("Research, buildings and achievements are available.")
                        .foregroundStyle(.secondary)
                }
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
                    LabeledContent("Building types", value: summary.buildingTypeCount.formatted())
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

private struct ProfilesView: View {
    var body: some View {
        ContentUnavailableView {
            Label("Local profiles", systemImage: "person.crop.circle")
        } description: {
            Text("Profile creation and progress storage will be available in a later milestone.")
        }
        .navigationTitle("Profiles")
    }
}

private struct SettingsView: View {
    var body: some View {
        List {
            Section("About") {
                LabeledContent("App version", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—")
                LabeledContent("Build", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "—")
                Text("Unofficial, noncommercial fan project. Not affiliated with the game publisher.")
                    .foregroundStyle(.secondary)
            }
            Section("Game names") {
                Text("Game names use the supplied game translation file. Missing names use its fallbacks; resource labels may be provisional. Original names remain available for comparison.").foregroundStyle(.secondary)
            }
            Section("Privacy") {
                Text("This preview does not use a game account, analytics or a backend.")
            }
        }
        .navigationTitle("Settings")
    }
}
