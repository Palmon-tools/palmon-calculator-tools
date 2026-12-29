import SwiftUI
import UniformTypeIdentifiers
import PalmonCore

// Fixed cross-language suffix contract: M = 10^6, B = 10^9; no other suffixes.
struct ResourceAmountText: View {
    let amount: Int64
    @State private var exact = false
    var body: some View {
        Button {
            exact.toggle()
        } label: {
            Text(verbatim: exact ? amount.formatted(.number.locale(AppText.locale)) : ResourceDisplay.compact(amount, locale: AppText.locale)).monospacedDigit()
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: amount.formatted(.number.locale(AppText.locale))))
        .accessibilityHint(Text("Tap to show exact amount"))
    }
}
@MainActor
final class BuildingViewModel: ObservableObject {
    @Published private(set) var progress=BuildingProgress()
    @Published private(set) var snapshot: BuildingSnapshot?
    @Published var errorMessage: AppFailure?
    @Published private(set) var storageBlocked=false
    let calculator: BuildingCalculator
    private let persist: (BuildingProgress) throws -> Void
    private var techLevels: [String:Int]
    init(instances:[BuildingInstance], technologyLevels:[String:Int], initial:BuildingProgress, persist:@escaping (BuildingProgress) throws -> Void) {
        calculator=BuildingCalculator(instances:instances); techLevels=technologyLevels
        self.persist=persist
        progress=calculator.normalized(initial)
        refresh(technologyLevels)
    }
    func refresh(_ levels:[String:Int]) {
        guard levels != techLevels || snapshot == nil else { return }
        techLevels=levels
        do { snapshot=try calculator.evaluate(progress,technologyLevels:levels); errorMessage=nil }
        catch { errorMessage=AppFailure.classify(error); snapshot=nil }
    }
    func current(_ item:BuildingInstance)->Decimal { calculator.current(item,progress) }
    func target(_ item:BuildingInstance)->Decimal { calculator.target(item,progress) }
    @discardableResult func commit(_ candidate:BuildingProgress)->Bool {
        guard !storageBlocked else { return false }
        do {
            let p=calculator.normalized(candidate)
            let evaluated=try calculator.evaluate(p,technologyLevels:techLevels)
            try persist(p)
            progress=p; snapshot=evaluated; errorMessage=nil; return true
        } catch { errorMessage=AppFailure.classify(error); return false }
    }
    func set(_ item:BuildingInstance, level:Decimal, target:Bool) {
        var p=progress
        if target { p.targets[item.id]=level } else { p.levels[item.id]=level }
        commit(p)
    }
    func setAll(maxed:Bool) {
        var p=progress
        p.levels=maxed ? Dictionary(uniqueKeysWithValues:calculator.instances.map { ($0.id,calculator.maximum($0)) }) : [:]
        commit(p)
    }
    func setTargets(maxed:Bool) {
        var p=progress
        p.targets=maxed ? Dictionary(uniqueKeysWithValues:calculator.instances.map { ($0.id,calculator.maximum($0)) }) : [:]
        commit(p)
    }
    func setModifiers(_ m:BuildingModifiers)->Bool {
        var p=progress; p.modifiers=m; return commit(p)
    }
}

private struct BuildingDocument: FileDocument {
    static var readableContentTypes:[UTType] { [.json] }
    var data=Data("{}".utf8)
    init(data:Data=Data("{}".utf8)) { self.data=data }
    init(configuration:ReadConfiguration) throws {
        guard let data=configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        self.data=data
    }
    func fileWrapper(configuration:WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents:data) }
}
private enum BuildingAction {
    case reset, max, defaultTargets, maxTargets, imported(BuildingProgress)
    var title:LocalizedStringKey {
        switch self {
        case .reset: "Reset all levels"
        case .max: "Max all levels"
        case .defaultTargets: "Reset targets"
        case .maxTargets: "Max all targets"
        case .imported: "Replace saved levels"
        }
    }
}

struct BuildingCalculatorView: View {
    @ObservedObject var model:BuildingViewModel
    @ObservedObject var tech:TechnologyViewModel
    @State private var query=""
    @State private var hideDone=false
    @State private var modifiers=false
    @State private var importing=false
    @State private var exporting=false
    @State private var document=BuildingDocument()
    @State private var action:BuildingAction?
    @State private var confirm=false
    private var filtered:[BuildingInstance] {
        model.calculator.instances.filter {
            (!hideDone || model.current($0) < model.target($0)) &&
            (query.isEmpty || GameText.matches($0.building.displayName, query, key: $0.building.nameKey) || $0.id.localizedCaseInsensitiveContains(query))
        }
    }
    var body: some View {
        List {
            if let error=model.errorMessage { Section { Text(verbatim: error.message).foregroundStyle(.orange).textSelection(.enabled) }.palmonRows() }
            if model.storageBlocked { Text("Saved progress could not be opened. Editing is disabled to protect the file.") }
            if tech.storageBlocked { Text("Research progress unavailable; automatic bonuses may be incomplete.").foregroundStyle(.orange) }
            if let s=model.snapshot {
                Section("Remaining total") {
                    LabeledContent("Targets reached",value:"\(s.reachedTargets)/\(model.calculator.instances.count)")
                    LabeledContent("Remaining upgrades",value:s.grand.stages.formatted(.number.locale(AppText.locale)))
                    BuildingTotalsView(totals:s.grand)
                    Text("Building work time, not an estimated completion date.").font(.caption).foregroundStyle(.secondary)
                }.palmonRows()
                Section("Automatic bonuses") {
                    InputHelpRow("Development resource reduction", topic: .developmentBuildingCost) { LabeledContent("Development resource reduction",value:s.factors.developmentResourcePct.formatted(.number.locale(AppText.locale))+"%") }
                    InputHelpRow("Development building speed", topic: .developmentBuildingSpeed) { LabeledContent("Development building speed",value:s.factors.developmentSpeedPct.formatted(.number.locale(AppText.locale))+"%") }
                    InputHelpRow("Master Mason (min)", topic: .masterMason) { LabeledContent("Master Mason (min)",value:s.factors.masterMasonMinutes.formatted(.number.locale(AppText.locale))) }
                    InputHelpRow("Building speed", topic: .totalSpeed) { LabeledContent("Building speed",value:s.factors.speedBonusPct.formatted(.number.locale(AppText.locale))+"%") }
                    InputHelpRow("Flat time reduction per level", topic: .flatTime) { LabeledContent("Flat time reduction per level") { DurationAmountText(seconds: s.factors.flatSeconds) } }
                    InputHelpRow("Additional desert building speed", topic: .desertGeneral) { LabeledContent("Additional desert building speed",value:model.progress.modifiers.desertGeneral.formatted(.number.locale(AppText.locale))+"%") }
                    Button("Building modifiers",systemImage:"slider.horizontal.3") { modifiers=true }.disabled(model.storageBlocked)
                }.palmonRows()
            }
            Section("Buildings") {
                Toggle("Hide completed buildings",isOn:$hideDone)
                ForEach(filtered) { item in
                    NavigationLink {
                        BuildingDetailView(model:model,item:item)
                    } label: {
                        VStack(alignment:.leading,spacing:4) {
                            HStack { CatalogIcon(folder: "building_icons", asset: item.building.iconSpritePath, fallback: "building.2"); Text(verbatim:GameText.name(item.building.displayName, key: item.building.nameKey) + (item.slot>1 ? " #\(item.slot)" : "")).font(.headline) }
                            Text(verbatim:"\(decimalText(model.current(item))) → \(decimalText(model.target(item)))").foregroundStyle(.secondary)
                            if let subtotal=model.snapshot?.instances[item.id] {
                                Text(verbatim:timeText(Double(subtotal.adjustedTimeSeconds))).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }.palmonRows()
            Section("Progress actions") {
                Button("Import levels",systemImage:"square.and.arrow.down") { importing=true }
                Button("Export levels",systemImage:"square.and.arrow.up") {
                    do { document=BuildingDocument(data:try BuildingLegacyFormat.exportProgress(model.progress,calculator:model.calculator)); exporting=true }
                    catch { model.errorMessage=AppFailure.classify(error) }
                }
                Button("Reset all levels",role:.destructive) { action = .reset; confirm=true }
                Button("Max all levels",role:.destructive) { action = .max; confirm=true }
                Button("Reset targets") { action = .defaultTargets; confirm=true }
                Button("Max all targets") { action = .maxTargets; confirm=true }
            }.palmonRows().disabled(model.storageBlocked)
        }
        .palmonPage().tint(PalmonTheme.amber)
        .navigationTitle("Buildings")
        .searchable(text:$query,prompt:"Search buildings")
        .onAppear { model.refresh(tech.progress.levels) }
        .onChange(of:tech.progress.levels) { _, levels in model.refresh(levels) }
        .sheet(isPresented:$modifiers) { BuildingModifiersView(model:model) }
        .fileImporter(isPresented:$importing,allowedContentTypes:[.json]) { result in
            do {
                let url=try result.get(), access=url.startAccessingSecurityScopedResource()
                defer { if access { url.stopAccessingSecurityScopedResource() } }
                let size=try url.resourceValues(forKeys:[.fileSizeKey]).fileSize ?? 0
                guard size <= 5*1024*1024 else { throw BuildingError.invalidImport }
                action = .imported(try BuildingLegacyFormat.importProgress(Data(contentsOf:url),calculator:model.calculator,modifiers:model.progress.modifiers)); confirm=true
            } catch { model.errorMessage=AppFailure.classify(error) }
        }
        .fileExporter(isPresented:$exporting,document:document,contentType:.json,defaultFilename:"current_building_levels") { result in
            if case .failure(let e)=result { model.errorMessage=AppFailure.classify(e) }
        }
        .confirmationDialog("Confirm progress change",isPresented:$confirm,titleVisibility:.visible,presenting:action) { a in
            Button(a.title,role:.destructive) {
                switch a {
                case .reset: model.setAll(maxed:false)
                case .max: model.setAll(maxed:true)
                case .defaultTargets: model.setTargets(maxed:false)
                case .maxTargets: model.setTargets(maxed:true)
                case .imported(let p): model.commit(p)
                }
            }
        } message: { _ in Text("This changes your saved building levels or targets. Modifiers are kept.") }
    }
}
private func decimalText(_ v:Decimal)->String { NSDecimalNumber(decimal:v).stringValue }

private struct BuildingDetailView:View {
    @ObservedObject var model:BuildingViewModel
    let item:BuildingInstance
    private func picker(_ label:LocalizedStringKey,target:Bool)->some View {
        InputHelpRow(label, topic: target ? .targetBuilding : .currentBuilding) {
            Picker(label,selection:Binding(get:{target ? model.target(item) : model.current(item)},set:{model.set(item,level:$0,target:target)})) {
                ForEach(model.calculator.sequence(item),id:\.self) { value in Text(verbatim:decimalText(value)).tag(value) }
            }.disabled(model.storageBlocked)
        }
    }
    var body:some View {
        List {
            CatalogHeading(name: item.building.displayName, key: item.building.nameKey, folder: "building_icons", asset: item.building.iconSpritePath, fallback: "building.2")
            Section {
                picker("Current level",target:false)
                picker("Target level",target:true)
            }.palmonRows()
            if let error=model.errorMessage { Text(verbatim: error.message).foregroundStyle(.orange) }
            if let s=model.snapshot, let totals=s.instances[item.id] {
                Section("Remaining total") {
                    InputHelpRow("Building speed", topic: .totalSpeed) { LabeledContent("Building speed",value:(s.factors.speedBonusPct + model.progress.modifiers.desertSpeed(item.building.buildType)).formatted(.number.locale(AppText.locale))+"%") }
                    BuildingTotalsView(totals:totals)
                }.palmonRows()
                Section("Level details") {
                    ForEach(model.calculator.upcoming(item,model.progress),id:\.levelLabel) { level in
                        DisclosureGroup {
                            if let t=try? model.calculator.levelBreakdown(level,type:item.building.buildType,modifiers:model.progress.modifiers,factors:s.factors) {
                                BuildingTotalsView(totals:t)
                            }
                            if !level.prerequisiteBuildings.isEmpty {
                                Text("Requirements").font(.caption.bold())
                                ForEach(Array(level.prerequisiteBuildings.enumerated()),id:\.offset) { _,req in
                                    Text(verbatim:"\(GameText.name(req.displayName, key: req.nameKey)) · \(req.atLevel)").font(.caption)
                                }
                            }
                        } label: { Text(verbatim:level.levelLabel) }
                    }
                }.palmonRows()
            }
        }.palmonPage().tint(PalmonTheme.amber).navigationTitle(GameText.name(item.building.displayName, key: item.building.nameKey) + (item.slot>1 ? " #\(item.slot)" : ""))
    }
}
private struct BuildingTotalsView:View {
    let totals:BuildingTotals
    var body:some View {
        VStack(alignment:.leading,spacing:6) {
            ForEach(totals.rawResources.keys.sorted(),id:\.self) { key in
                if let raw=totals.rawResources[key],let net=totals.adjustedResources[key] {
                    HStack {
                        ResourceLabel(key: key == "resource_42" ? "Pharaoh Coin" : key)
                        Spacer()
                        VStack(alignment:.trailing) {
                            ResourceAmountText(amount:net)
                            if raw != net { HStack { Text("Raw"); ResourceAmountText(amount:raw) }.font(.caption).foregroundStyle(.secondary) }
                        }
                    }
                }
            }
            LabeledContent("Building work time") { DurationAmountText(seconds: Double(totals.adjustedTimeSeconds)) }
            if totals.rawTimeSeconds != totals.adjustedTimeSeconds {
                LabeledContent("Raw time") { DurationAmountText(seconds: Double(totals.rawTimeSeconds)) }.font(.caption).foregroundStyle(.secondary)
            }
        }.font(.subheadline)
    }
}
private struct BuildingModifiersView:View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var model:BuildingViewModel
    @State private var draft: BuildingModifiers
    init(model: BuildingViewModel) {
        self.model = model
        _draft = State(initialValue: model.progress.modifiers)
    }
    private func picker(_ label:LocalizedStringKey,topic:InputHelpTopic,_ key:WritableKeyPath<BuildingModifiers,Double>,_ values:[Double],unit:String="%",names:[Double:String]=[:])->some View {
        InputHelpRow(label, topic: topic) {
            Picker(label,selection:Binding(get:{draft[keyPath:key]},set:{draft[keyPath:key]=$0})) {
                ForEach(values,id:\.self) { v in
                    Text(verbatim:(names[v].map { AppText.string($0) + " · " } ?? "") + v.formatted(.number.locale(AppText.locale))+unit).tag(v)
                }
            }
        }
    }
    private var five:[Double] { (0...5).map(Double.init) }
    var body:some View {
        NavigationStack {
            Form {
                Section("Building speed") {
                    picker("Title",topic:.title,\.title,[0,15,20,25,30,40,50,60],names:[15:AppText.title("Consort",condition:"S3 defence lost"),20:AppText.title("Consort")+" / "+AppText.title("Scientist",condition:"S3 defence lost"),25:AppText.title("Scientist")+" / "+AppText.title("Consort",condition:"Cross-server win"),30:AppText.title("Scientist",condition:"Cross-server win"),40:AppText.title("Architect",condition:"S3 defence lost"),50:AppText.title("Architect"),60:AppText.title("Architect / Warden",condition:"Cross-server win")])
                    picker("Construction aid",topic:.aid,\.constructionAid,[0,10,20])
                    picker("VIP level",topic:.vip,\.vip,[0,5,10,20,30,50],names:[5:"VIP 3–4",10:"VIP 5",20:"VIP 6–7",30:"VIP 8",50:"VIP 9+"])
                    InputHelpRow("Lifetime pass (+30%)", topic: .lifetimePass) { Toggle("Lifetime pass (+30%)",isOn:$draft.lifetimePass) }
                    InputHelpRow("Monthly pass (+10%)", topic: .monthlyPass) { Toggle("Monthly pass (+10%)",isOn:$draft.monthlyPass) }
                    picker("Guild official",topic:.guildBuilding,\.guildOfficialPct,[0,2])
                    picker("Sanctum buff",topic:.sanctumBuilding,\.sanctumPct,[0,20,21,22])
                    picker("Guild technology",topic:.guildTechBuilding,\.allianceTechPct,(0...10).map(Double.init))
                }.palmonRows()
                Section("Resource and time reductions") {
                    picker("Cost Cutter",topic:.costCutter,\.builderClassPct,five)
                    picker("Master Builder",topic:.masterBuilder,\.masterBuilderPct,five.map{$0*5})
                    picker("Builder's Passion",topic:.buildersPassion,\.builderPassionMin,five.map{$0*36},unit:" min")
                    InputHelpRow("Palmon time bonus (min)", topic: .palmonBuilding) {
                        LabeledContent("Palmon time bonus (min)") {
                            TextField("0",value:$draft.palmonBuildMin,format:.number.precision(.fractionLength(0...4)).locale(AppText.locale)).keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                        }
                    }
                    Text("Do not include the automatic Master Mason bonus in Palmon time.").font(.caption).foregroundStyle(.secondary)
                }.palmonRows()
                Section("Desert technology") {
                    picker("Advanced Engineering I",topic:.desertGeneral,\.desertAdvEng,five)
                    picker("Advanced Engineering II",topic:.desertGeneral,\.desertAdvEng2,five)
                    picker("Advanced Engineering III",topic:.desertGeneral,\.desertAdvEng3,five)
                    picker("Building Expansion I",topic:.desertGeneral,\.desertExpansion,five)
                    picker("Building Expansion II",topic:.desertGeneral,\.desertExpansion2,five)
                    picker("Building Expansion III",topic:.desertGeneral,\.desertExpansion3,five)
                    picker("Sandcraft",topic:.sandcraft,\.desertSandcraft,five)
                    picker("Prospect Tech",topic:.prospect,\.desertProspect,five)
                    picker("Oracle Craftsmanship",topic:.oracle,\.desertOracle,five)
                    picker("Colossus Build",topic:.colossus,\.desertColossus,five)
                    picker("Barracks Fort",topic:.barracks,\.desertBarracks,five)
                    picker("Build Calculus",topic:.buildCalculus,\.desertCalculus,five.map{$0*0.5})
                }.palmonRows()
                if let error=model.errorMessage { Text(verbatim: error.message).foregroundStyle(.orange) }
            }.palmonPage().tint(PalmonTheme.amber).navigationTitle("Building modifiers")
                .toolbar {
                    ToolbarItem(placement:.cancellationAction) { Button("Cancel") { dismiss() } }
                    ToolbarItem(placement:.confirmationAction) { Button("Save") { if model.setModifiers(draft) { dismiss() } } }
                }
        }
    }
}
