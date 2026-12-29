import SwiftUI
import UniformTypeIdentifiers
import PalmonCore

@MainActor
final class TechnologyViewModel: ObservableObject {
    @Published private(set) var progress = TechnologyProgress()
    @Published private(set) var snapshot: TechnologySnapshot?
    @Published var errorMessage: AppFailure?
    @Published private(set) var storageBlocked = false
    let calculator: TechnologyCalculator
    private let persist: (TechnologyProgress) throws -> Void

    init(catalog: TechnologyCatalog, initial: TechnologyProgress, persist: @escaping (TechnologyProgress) throws -> Void) {
        calculator = TechnologyCalculator(catalog: catalog)
        self.persist = persist
        progress = initial
        do { snapshot = try calculator.evaluate(progress) }
        catch { errorMessage = AppFailure.classify(error); storageBlocked = true }
    }

    var trees: [TechnologyTree] { calculator.catalog.trees }
    func level(_ tech: Technology) -> Int { progress.levels[tech.id, default: 0] }

    @discardableResult
    private func commit(_ candidate: TechnologyProgress) -> Bool {
        guard !storageBlocked else { return false }
        do {
            let evaluated = try calculator.evaluate(candidate)
            try persist(candidate)
            progress = candidate
            snapshot = evaluated
            errorMessage = nil
            return true
        } catch {
            errorMessage = AppFailure.classify(error)
            return false
        }
    }

    func setLevel(_ tech: Technology, _ level: Int) {
        var next = progress
        next.levels[tech.id] = min(max(0, level), tech.maxLevel)
        commit(next)
    }
    func setAll(maxed: Bool) {
        var next = progress
        next.levels = maxed ? calculator.maximums : [:]
        commit(next)
    }
    func setTree(_ tree: TechnologyTree, maxed: Bool) {
        var next = progress
        for tech in tree.techs { next.levels[tech.id] = maxed ? tech.maxLevel : 0 }
        commit(next)
    }
    @discardableResult
    func setModifiers(_ modifiers: TechnologyModifiers) -> Bool {
        var next = progress
        next.modifiers = modifiers.normalized()
        return commit(next)
    }
    func readImport(_ data: Data) throws -> [String: Int] {
        try TechnologyLegacyFormat.importLevels(data, maximums: calculator.maximums)
    }
    func applyImport(_ levels: [String: Int]) {
        var next = progress
        next.levels = levels
        commit(next)
    }
    func exportData() throws -> Data {
        guard !storageBlocked else { throw CocoaError(.fileReadCorruptFile) }
        return try TechnologyLegacyFormat.exportLevels(progress.levels, maximums: calculator.maximums)
    }
    func levelTotals(_ level: TechnologyLevel) -> TechnologyTotals? {
        guard let factors = snapshot?.factors else { return nil }
        return try? calculator.levelBreakdown(level, factors: factors)
    }
}

private struct LegacyTechnologyDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data
    init(data: Data = Data("{}".utf8)) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        self.data = data
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}

private enum TechnologyAction {
    case resetAll, maxAll, importLevels([String: Int])
    var title: LocalizedStringKey {
        switch self {
        case .resetAll: "Reset all levels"
        case .maxAll: "Max all levels"
        case .importLevels: "Replace saved levels"
        }
    }
}

struct TechnologyCalculatorView: View {
    @ObservedObject var model: TechnologyViewModel
    @State private var query = ""
    @State private var hideMaxed = false
    @State private var showModifiers = false
    @State private var importing = false
    @State private var exporting = false
    @State private var exportDocument = LegacyTechnologyDocument()
    @State private var action: TechnologyAction?
    @State private var confirmAction = false

    private var filteredTrees: [TechnologyTree] {
        model.trees.filter { tree in
            !hideMaxed || tree.techs.contains { model.level($0) < $0.maxLevel }
        }
    }
    private var matchingTechs: [Technology] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return model.trees.flatMap { tree in
            tree.techs.filter { tech in
                (!hideMaxed || model.level(tech) < tech.maxLevel) &&
                (GameText.matches(tech.displayName, q, key: tech.nameKey) || GameText.matches(tree.displayName, q, key: tree.nameKey) || tech.nameKey.localizedCaseInsensitiveContains(q))
            }
        }
    }

    var body: some View {
        List {
            if let error = model.errorMessage {
                Section { Text(verbatim: error.message).font(.footnote).foregroundStyle(.orange).textSelection(.enabled) }.palmonRows()
            }
            if model.storageBlocked {
                Section { Text("Saved progress could not be opened. Editing is disabled to protect the file.").foregroundStyle(.secondary) }.palmonRows()
            }
            if let snapshot = model.snapshot {
                Section("Remaining total") {
                    TechnologyTotalsView(totals: snapshot.grand)
                    if !model.progress.modifiers.squad4Active {
                        Text("Squad 4 is excluded from overall totals.").font(.footnote).foregroundStyle(.secondary)
                    }
                    Text("Research work time, not an estimated completion date.").font(.footnote).foregroundStyle(.secondary)
                }.palmonRows()
                Section("Research modifiers") {
                    Button { showModifiers = true } label: {
                        HStack {
                            Text("Research modifiers")
                            Spacer()
                            Text("+\(snapshot.factors.speedBonusPct.formatted(.number.precision(.fractionLength(0...2)).locale(AppText.locale)))%")
                                .foregroundStyle(.secondary)
                        }
                    }
                    .disabled(model.storageBlocked)
                    InputHelpRow("Flat time reduction per level", topic: .flatTime) { LabeledContent("Flat time reduction per level") { DurationAmountText(seconds: snapshot.factors.flatSeconds) } }
                }.palmonRows()
            }
            Section {
                Toggle("Hide completed technologies", isOn: $hideMaxed)
            }.palmonRows()
            if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Section("Research trees") {
                    ForEach(filteredTrees) { tree in
                        NavigationLink {
                            TechnologyTreeView(model: model, tree: tree)
                        } label: {
                            VStack(alignment: .leading, spacing: 5) {
                                HStack { CatalogIcon(folder: "tech_icons", asset: tree.iconSpritePath, fallback: "flask"); Text(verbatim: GameText.name(tree.displayName, key: tree.nameKey)).font(.headline) }
                                let complete = tree.techs.filter { model.level($0) >= $0.maxLevel }.count
                                PalmonProgressBar(fraction: Double(complete) / Double(max(1, tree.techs.count)), accent: PalmonTheme.accent)
                                HStack {
                                    Text(verbatim: "\(complete) / \(tree.techs.count)")
                                    Spacer()
                                    if let totals = model.snapshot?.trees[tree.id] {
                                        Text(timeText(totals.adjustedTimeSeconds))
                                    }
                                }
                                .font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }.palmonRows()
            } else {
                Section("Technologies") {
                    ForEach(matchingTechs) { tech in TechnologyRow(model: model, tech: tech) }
                    if matchingTechs.isEmpty { Text("No matching technologies").foregroundStyle(.secondary) }
                }.palmonRows()
            }
        }
        .palmonPage().tint(PalmonTheme.accent)
        .navigationTitle("Technology")
        .searchable(text: $query, prompt: Text("Search technologies"))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button("Import levels", systemImage: "square.and.arrow.down") { importing = true }
                    Button("Export levels", systemImage: "square.and.arrow.up") {
                        do { exportDocument = LegacyTechnologyDocument(data: try model.exportData()); exporting = true }
                        catch { model.errorMessage = AppFailure.classify(error) }
                    }
                    Divider()
                    Button("Max all levels", role: .destructive) { action = .maxAll; confirmAction = true }
                    Button("Reset all levels", role: .destructive) { action = .resetAll; confirmAction = true }
                } label: { Image(systemName: "ellipsis.circle").accessibilityLabel("Progress actions") }
                .disabled(model.storageBlocked)
            }
        }
        .sheet(isPresented: $showModifiers) { TechnologyModifiersView(model: model) }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            do {
                let url = try result.get()
                let accessed = url.startAccessingSecurityScopedResource()
                defer { if accessed { url.stopAccessingSecurityScopedResource() } }
                let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
                guard size <= 5 * 1024 * 1024 else { throw TechnologyProgressError.invalidImport }
                action = .importLevels(try model.readImport(Data(contentsOf: url)))
                confirmAction = true
            } catch { model.errorMessage = AppFailure.classify(error) }
        }
        .fileExporter(isPresented: $exporting, document: exportDocument, contentType: .json, defaultFilename: "current_levels") { result in
            if case .failure(let error) = result { model.errorMessage = AppFailure.classify(error) }
        }
        .confirmationDialog("Confirm progress change", isPresented: $confirmAction, titleVisibility: .visible, presenting: action) { item in
            Button(item.title, role: .destructive) {
                switch item {
                case .resetAll: model.setAll(maxed: false)
                case .maxAll: model.setAll(maxed: true)
                case .importLevels(let levels): model.applyImport(levels)
                }
            }
        } message: { _ in
            Text("This changes your saved technology levels. Modifiers are kept.")
        }
    }
}

private struct TechnologyTreeView: View {
    @ObservedObject var model: TechnologyViewModel
    let tree: TechnologyTree
    @State private var hideMaxed = false
    @State private var maxAction = false
    @State private var confirm = false

    var body: some View {
        List {
            CatalogHeading(name: tree.displayName, key: tree.nameKey, folder: "tech_icons", asset: tree.iconSpritePath, fallback: "flask")
            if let error = model.errorMessage { Text(verbatim: error.message).font(.footnote).foregroundStyle(.orange) }
            if let totals = model.snapshot?.trees[tree.id] {
                Section("Remaining total") { TechnologyTotalsView(totals: totals) }.palmonRows()
            }
            if tree.label == "Squad 4" {
                Section {
                    InputHelpRow("Include Squad 4 in totals", topic: .squad4) {
                        Toggle("Include Squad 4 in totals", isOn: Binding(
                            get: { model.progress.modifiers.squad4Active },
                            set: { value in var m = model.progress.modifiers; m.squad4Active = value; model.setModifiers(m) }
                        )).disabled(model.storageBlocked)
                    }
                }.palmonRows()
            }
            Section {
                Toggle("Hide completed technologies", isOn: $hideMaxed)
                Button("Max tree levels", systemImage: "checkmark.circle") {
                    maxAction = true
                    confirm = true
                }
                .disabled(model.storageBlocked)
            }.palmonRows()
            if !tree.unlockBuildingsAnyOf.isEmpty || tree.openDayAfter > 0 || tree.seasonRestriction.count == 2 {
                Section("Requirements") {
                    if !tree.unlockBuildingsAnyOf.isEmpty {
                        Text("Any of the following buildings").font(.caption).foregroundStyle(.secondary)
                        ForEach(Array(tree.unlockBuildingsAnyOf.enumerated()), id: \.offset) { _, p in
                            Text(verbatim: "\(GameText.name(p.displayName, key: p.nameKey)) · Lv. \(p.atLevel)")
                        }
                    }
                    if tree.openDayAfter > 0 {
                        LabeledContent("Server day", value: String(tree.openDayAfter))
                    }
                    if tree.seasonRestriction.count == 2 {
                        LabeledContent("Season / day", value: "\(tree.seasonRestriction[0]) / \(tree.seasonRestriction[1])")
                    }
                }.palmonRows()
            }
            ForEach(Set(tree.techs.map(\.layers)).sorted(), id: \.self) { layer in
                let visible = tree.techs.filter { $0.layers == layer && (!hideMaxed || model.level($0) < $0.maxLevel) }.sorted { $0.techType < $1.techType }
                if !visible.isEmpty {
                    Section {
                        ForEach(visible) { tech in TechnologyRow(model: model, tech: tech) }
                    } header: {
                        HStack(spacing: 4) { Text("Layer"); Text(verbatim: String(layer)) }
                    }.palmonRows()
                }
            }
        }
        .palmonPage().tint(PalmonTheme.accent)
        .navigationTitle(GameText.name(tree.displayName, key: tree.nameKey))
        .toolbar {
            Menu {
                Button("Reset tree levels", role: .destructive) { maxAction = false; confirm = true }
            } label: { Image(systemName: "ellipsis.circle").accessibilityLabel("Progress actions") }
            .disabled(model.storageBlocked)
        }
        .confirmationDialog("Confirm progress change", isPresented: $confirm, titleVisibility: .visible) {
            if maxAction { Button("Max tree levels", role: .destructive) { model.setTree(tree, maxed: true) } }
            else { Button("Reset tree levels", role: .destructive) { model.setTree(tree, maxed: false) } }
        }
    }
}

private struct TechnologyRow: View {
    @ObservedObject var model: TechnologyViewModel
    let tech: Technology

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            NavigationLink { TechnologyDetailView(model: model, tech: tech) } label: {
                VStack(alignment: .leading, spacing: 4) {
                    HStack { CatalogIcon(folder: "tech_icons", asset: tech.iconSpritePath, fallback: "flask"); Text(verbatim: GameText.name(tech.displayName, key: tech.nameKey)).font(.headline) }
                    if let totals = model.snapshot?.technologies[tech.id] {
                        Text(timeText(totals.adjustedTimeSeconds)).font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            LevelStepper(model: model, tech: tech)
        }
        .padding(.vertical, 4)
    }
}

private struct LevelStepper: View {
    @ObservedObject var model: TechnologyViewModel
    let tech: Technology
    var body: some View {
        Stepper(value: Binding(get: { model.level(tech) }, set: { model.setLevel(tech, $0) }), in: 0...tech.maxLevel) {
            HStack {
                Text("Current level")
                Text(verbatim: "\(model.level(tech)) / \(tech.maxLevel)").monospacedDigit()
            }.font(.subheadline)
        }.disabled(model.storageBlocked)
    }
}

private struct TechnologyDetailView: View {
    @ObservedObject var model: TechnologyViewModel
    let tech: Technology
    var body: some View {
        List {
            CatalogHeading(name: tech.displayName, key: tech.nameKey, folder: "tech_icons", asset: tech.iconSpritePath, fallback: "flask")
            if let error = model.errorMessage { Text(verbatim: error.message).font(.footnote).foregroundStyle(.orange) }
            Section {
                InputHelpRow("Current level", topic: .currentResearch) {
                    Picker("Current level", selection: Binding(
                        get: { model.level(tech) },
                        set: { model.setLevel(tech, $0) }
                    )) {
                        ForEach(0...tech.maxLevel, id: \.self) { value in
                            Text(verbatim: String(value)).tag(value)
                        }
                    }
                    .disabled(model.storageBlocked)
                }
            }.palmonRows()
            if let totals = model.snapshot?.technologies[tech.id] {
                Section("Remaining total") { TechnologyTotalsView(totals: totals) }.palmonRows()
            }
            Section("Level details") {
                let upcoming = tech.levels.filter { $0.level > model.level(tech) && $0.level != 0 }
                if upcoming.isEmpty { Text("Maximum level reached").foregroundStyle(.secondary) }
                ForEach(upcoming) { level in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack { Text("Level"); Text(verbatim: String(level.level)) }.font(.headline)
                        if let totals = model.levelTotals(level) { TechnologyTotalsView(totals: totals) }
                        if !level.prerequisiteBuildings.isEmpty || !level.prerequisiteTechs.isEmpty {
                            Text("Requirements").font(.subheadline.bold())
                            ForEach(Array(level.prerequisiteBuildings.enumerated()), id: \.offset) { _, p in
                                Text(verbatim: "\(GameText.name(p.displayName, key: p.nameKey)) · Lv. \(p.atLevel)").font(.caption)
                            }
                            ForEach(Array(level.prerequisiteTechs.enumerated()), id: \.offset) { _, p in
                                Text(verbatim: "\(GameText.name(p.displayName, key: p.nameKey)) · Lv. \(p.atLevel)").font(.caption)
                            }
                        }
                    }.padding(.vertical, 4)
                }
            }.palmonRows()
        }
        .palmonPage().tint(PalmonTheme.accent)
        .navigationTitle(GameText.name(tech.displayName, key: tech.nameKey))
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct TechnologyTotalsView: View {
    let totals: TechnologyTotals
    private var keys: [String] {
        let first = ["Gold", "Lumber", "Steel", "Electricity"]
        return first.filter { totals.rawResources[$0] != nil } +
            totals.rawResources.keys.filter { !first.contains($0) }.sorted()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(keys, id: \.self) { key in
                if let raw = totals.rawResources[key], let net = totals.adjustedResources[key] {
                    HStack(alignment: .firstTextBaseline) {
                        ResourceLabel(key: key)
                        Spacer()
                        VStack(alignment: .trailing) {
                            ResourceAmountText(amount: net)
                            if raw != net {
                                HStack(spacing: 4) {
                                    Text("Raw")
                                    ResourceAmountText(amount: raw)
                                }.font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            LabeledContent("Research work time") { DurationAmountText(seconds: totals.adjustedTimeSeconds) }
            if Double(totals.rawTimeSeconds) != totals.adjustedTimeSeconds {
                LabeledContent("Raw time") { DurationAmountText(seconds: Double(totals.rawTimeSeconds)) }.font(.caption).foregroundStyle(.secondary)
            }
        }.font(.subheadline)
    }
}

func timeText(_ seconds: Double) -> String {
    DurationDisplay.webCompact(seconds)
}

/// Compact display agrees with the web calculators; reveal every unit on tap.
struct DurationAmountText: View {
    let seconds: Double
    @State private var exact = false
    var body: some View {
        Button {
            exact.toggle()
        } label: {
            Text(verbatim: exact ? DurationDisplay.exact(seconds, locale: AppText.locale) : DurationDisplay.webCompact(seconds))
                .monospacedDigit()
                .multilineTextAlignment(.trailing)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: DurationDisplay.exact(seconds, locale: AppText.locale)))
        .accessibilityHint(Text("Tap to show exact time"))
    }
}

private struct TechnologyModifiersView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var model: TechnologyViewModel
    @State private var draft: TechnologyModifiers

    init(model: TechnologyViewModel) {
        self.model = model
        _draft = State(initialValue: model.progress.modifiers)
    }

    var body: some View {
        NavigationStack {
            Form {
                if let error = model.errorMessage { Text(verbatim: error.message).foregroundStyle(.orange).font(.footnote) }
                Section("Research bonuses") {
                    choice("Title", topic: .title, selection: $draft.title, options: [(0,"—"),(60,AppText.title("Scientist / Warden",condition:"Cross-server win")+" +60%"),(50,AppText.title("Scientist")+" +50%"),(40,AppText.title("Scientist",condition:"S3 defence lost")+" +40%"),(30,AppText.title("Architect",condition:"Cross-server win")+" +30%"),(25,AppText.title("Architect")+" / "+AppText.title("Consort",condition:"Cross-server win")+" +25%"),(20,AppText.title("Consort")+" / "+AppText.title("Architect",condition:"S3 defence lost")+" +20%"),(15,AppText.title("Consort",condition:"S3 defence lost")+" +15%")])
                    choice("Desert official", topic: .desertOfficial, selection: $draft.desertOfficialPct, options: [(0,"—"),(40,GameText.name("Sage of Oasis")+" +40%")])
                    percentage("Research aid", topic: .aid, selection: $draft.researchAid, values: [0,10,20])
                    choice("VIP level", topic: .vip, selection: $draft.vip, options: [(0,"—"),(5,"VIP 7 · +5%"),(10,"VIP 10 · +10%"),(15,"VIP 11 · +15%"),(20,"VIP 12 · +20%")])
                    choice("Guild official", topic: .guildResearch, selection: $draft.guildOfficialPct, options: [(0,"—"),(2,GameText.name("Polymath")+" +2%")])
                    choice("Sanctum buff", topic: .sanctumResearch, selection: $draft.sanctumPct, options: [(0,"—"),(20,"+20%"),(21,"+21%"),(22,"+22%")])
                    percentage("Guild technology", topic: .guildTechResearch, selection: $draft.allianceTechPct, values: Array(0...10).map(Double.init))
                    InputHelpRow("Lifetime pass (+30%)", topic: .lifetimePass) { Toggle("Lifetime pass (+30%)", isOn: $draft.lifetimePass) }
                    numeric("Limudroid research speed (%)", topic: .limudroidSpeed, value: $draft.limudroidPct)
                }.palmonRows()
                Section("Research queue") {
                    InputHelpRow("Research queue", topic: .queue) {
                        Picker("Research queue", selection: $draft.researchQueue) {
                            Text("Queue 1").tag(1)
                            Text("Queue 2").tag(2)
                        }
                    }
                    numeric("Field Lab 1 speed (%)", topic: .fieldLab, value: $draft.fieldlabSpeedPct1)
                    numeric("Field Lab 2 speed (%)", topic: .fieldLab, value: $draft.fieldlabSpeedPct2)
                }.palmonRows()
                Section("Resource and time reductions") {
                    percentage("Thrifty Science (%)", topic: .thriftyScience, selection: $draft.builderClassPct, values: Array(0...5).map(Double.init))
                    choice("Scholarly Passion", topic: .scholarlyPassion, selection: $draft.scholarlyPassionMin, options: [0,36,72,108,144,180].map { (Double($0), timeText(Double($0) * 60)) })
                    numeric("Palmon time bonus (min)", topic: .palmonResearch, value: $draft.limudroidMinuteBonus)
                    Text("Do not include the automatic Adept Academic bonus in Palmon time.").font(.footnote).foregroundStyle(.secondary)
                }.palmonRows()
                Section { InputHelpRow("Include Squad 4 in totals", topic: .squad4) { Toggle("Include Squad 4 in totals", isOn: $draft.squad4Active) } }.palmonRows()
                if let factors = model.snapshot?.factors {
                    Section("Automatic bonuses") {
                        InputHelpRow("Development resource reduction", topic: .developmentResearchCost) { LabeledContent("Development resource reduction", value: "\(factors.developmentResourcePct.formatted(.number.locale(AppText.locale)))%") }
                        InputHelpRow("Development research speed", topic: .developmentResearchSpeed) { LabeledContent("Development research speed", value: "\(factors.developmentSpeedPct.formatted(.number.locale(AppText.locale)))%") }
                        InputHelpRow("Guild Duel research speed", topic: .guildDuel) { LabeledContent("Guild Duel research speed", value: "\(factors.guildDuelSpeedPct.formatted(.number.locale(AppText.locale)))%") }
                        InputHelpRow("Adept Academic", topic: .adeptAcademic) { LabeledContent("Adept Academic", value: timeText(factors.adeptAcademicMinutes * 60)) }
                    }.palmonRows()
                }
            }
            .palmonPage().tint(PalmonTheme.accent)
            .navigationTitle("Research modifiers")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { if model.setModifiers(draft) { dismiss() } }
                }
            }
        }
    }

    private func choice(_ title: LocalizedStringKey, topic: InputHelpTopic, selection: Binding<Double>, options: [(Double, String)]) -> some View {
        InputHelpRow(title, topic: topic) {
            Picker(title, selection: selection) {
                ForEach(options.indices, id: \.self) { index in
                    Text(verbatim: AppText.string(options[index].1)).tag(options[index].0)
                }
            }
        }
    }
    private func percentage(_ title: LocalizedStringKey, topic: InputHelpTopic, selection: Binding<Double>, values: [Double]) -> some View {
        choice(title, topic: topic, selection: selection, options: values.map { ($0, "\($0.formatted(.number.locale(AppText.locale)))%") })
    }
    private func numeric(_ title: LocalizedStringKey, topic: InputHelpTopic, value: Binding<Double>) -> some View {
        InputHelpRow(title, topic: topic) {
            LabeledContent(title) {
                TextField("0", value: value, format: .number.precision(.fractionLength(0...2)).locale(AppText.locale))
                    .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
            }
        }
    }
}
