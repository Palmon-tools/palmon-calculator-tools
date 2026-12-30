import SwiftUI
import UniformTypeIdentifiers
import PalmonCore

@MainActor
final class FateViewModel: ObservableObject {
    @Published private(set) var progress=FateProgress()
    @Published private(set) var visibleSnapshot:FateSnapshot?
    @Published private(set) var storageBlocked=false
    @Published var errorMessage:AppFailure?
    let calculator:FateCalculator
    private let persist:(FateProgress) throws -> Void
    init(catalog:FateCatalog, initial:FateProgress, persist:@escaping (FateProgress) throws -> Void) {
        calculator=FateCalculator(catalog:catalog)
        self.persist=persist
        progress=calculator.normalized(initial)
        do { visibleSnapshot=try calculator.evaluate(progress) }
        catch { errorMessage=AppFailure.classify(error);storageBlocked=true }
    }
    @discardableResult func commit(_ candidate:FateProgress)->Bool {
        guard !storageBlocked else { return false }
        do {
            let p=calculator.normalized(candidate)
            let visible=try calculator.evaluate(p)
            try persist(p)
            progress=p;visibleSnapshot=visible;errorMessage=nil
            return true
        } catch { errorMessage=AppFailure.classify(error);return false }
    }
    func setStage(_ fate:Fate,_ stage:Int) {
        var p=progress;p.stages[String(fate.group)]=min(6,max(0,stage));commit(p)
    }
    func setAll(_ stage:Int) {
        let p=FateProgress(stages:Dictionary(uniqueKeysWithValues:calculator.fates.map { (String($0.group),stage) }))
        commit(p)
    }
}

private struct FateDocument:FileDocument {
    static var readableContentTypes:[UTType] { [.json] }
    var data=Data("{}".utf8)
    init(data:Data=Data("{}".utf8)) {self.data=data}
    init(configuration:ReadConfiguration)throws {
        guard let data=configuration.file.regularFileContents else {throw CocoaError(.fileReadCorruptFile)}
        self.data=data
    }
    func fileWrapper(configuration:WriteConfiguration)throws->FileWrapper {FileWrapper(regularFileWithContents:data)}
}
private enum FateAction {
    case reset,max,imported(FateProgress)
    var title:LocalizedStringKey {
        switch self {
        case .reset: "Reset all achievements"
        case .max: "Set all to stage VI"
        case .imported: "Replace saved stages"
        }
    }
}
private func stageLabel(_ stage:Int)->String {
    GameText.name(FateCalculator.roman[min(6,max(0,stage))], key: "common_stage_\(min(6,max(0,stage)))_title")
}

struct FateCalculatorView:View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ObservedObject var model:FateViewModel
    @State private var hideDone=false
    @State private var query=""
    @State private var action:FateAction?
    @State private var confirm=false
    @State private var importing=false
    @State private var exporting=false
    @State private var document=FateDocument()
    private var rows:[Fate] {
        model.calculator.filtered(model.progress,hideDone:hideDone,query:"").filter { fate in
            GameText.matches(fate.name, query, key: "fate_group_\(fate.group)") ||
            fate.heroes.contains { GameText.matches($0.name, query, key: "hero_\($0.id)") } ||
            fate.levels.contains { level in level.stats.contains { GameText.matches($0.name, query) } }
        }
    }
    private var snapshot:FateSnapshot? { model.visibleSnapshot }
    var body:some View {
        List {
            if let error=model.errorMessage { Text(verbatim: error.message).foregroundStyle(PalmonTheme.amber).textSelection(.enabled) }
            if model.storageBlocked { Text("Saved progress could not be opened. Editing is disabled to protect the file.") }
            if let totals=snapshot?.totals {
                Section("Achievement overview") {
                    LabeledContent("Activated",value:"\(totals.active)/\(totals.count)")
                    LabeledContent("At stage VI",value:totals.maxed.formatted(.number.locale(AppText.locale)))
                    LabeledContent("Achievement power") { ResourceAmountText(amount:totals.power) }
                    FateCostView(costs:totals.remaining)
                    Text("Totals include all selected available achievements, independent of search and completion filters.").font(.caption).foregroundStyle(.secondary)
                }.palmonRows()
                Section("Total bonuses") {
                    if totals.stats.isEmpty { Text("No achievement activated yet.").foregroundStyle(.secondary) }
                    else { FateStatsView(stats:totals.stats) }
                }.palmonRows()
            }
            Section("Achievements") {
                Toggle("Hide stage VI",isOn:$hideDone)
                if rows.isEmpty { Text("No matching achievements").foregroundStyle(.secondary) }
                ForEach(rows) { fate in
                    NavigationLink {
                        FateDetailView(model:model,fate:fate)
                    } label: {
                        AdaptiveValueRow {
                            VStack(alignment:.leading,spacing:4) {
                                Text(verbatim:GameText.name(fate.name, key: "fate_group_\(fate.group)")).font(.headline)
                                HStack(spacing: 3) {
                                    ForEach(Array(fate.heroes.prefix(4).enumerated()), id: \.offset) { _, hero in
                                        CatalogIcon(folder: "palmon_icons", asset: String(hero.id), size: 32, fallback: "pawprint")
                                    }
                                }
                                Text(verbatim:fate.heroes.map { GameText.name($0.name, key: "hero_\($0.id)") }.joined(separator:" · ")).font(.caption).foregroundStyle(.secondary).lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
                            }
                        } trailing: {
                            let st=model.calculator.stage(fate,model.progress)
                            if st==0 { Text("Not activated").font(.caption).foregroundStyle(.secondary) }
                            else { Text(verbatim:stageLabel(st)).font(.headline.monospacedDigit()).foregroundStyle(st==6 ? PalmonTheme.success : PalmonTheme.violet) }
                        }
                    }
                }
            }.palmonRows()
            Section("Progress actions") {
                Button("Import stages",systemImage:"square.and.arrow.down") {importing=true}
                Button("Export stages",systemImage:"square.and.arrow.up") {
                    do {document=FateDocument(data:try FateLegacyFormat.exportStages(model.progress,calculator:model.calculator));exporting=true}
                    catch {model.errorMessage=AppFailure.classify(error)}
                }
                Button("Reset all achievements",role:.destructive) {action = .reset;confirm=true}
                Button("Set all to stage VI",role:.destructive) {action = .max;confirm=true}
            }.palmonRows().disabled(model.storageBlocked)
        }
        .palmonPage().tint(PalmonTheme.gold)
        .navigationTitle("Achievements")
        .searchable(text:$query,prompt:"Search achievements, Palmon or bonuses")
        .fileImporter(isPresented:$importing,allowedContentTypes:[.json]) { result in
            do {
                let url=try result.get(),access=url.startAccessingSecurityScopedResource()
                defer {if access {url.stopAccessingSecurityScopedResource()}}
                let size=try url.resourceValues(forKeys:[.fileSizeKey]).fileSize ?? 0
                guard size<=5*1024*1024 else {throw FateCalculationError.invalidImport}
                action = .imported(try FateLegacyFormat.importStages(Data(contentsOf:url),calculator:model.calculator));confirm=true
            } catch {model.errorMessage=AppFailure.classify(error)}
        }
        .fileExporter(isPresented:$exporting,document:document,contentType:.json,defaultFilename:"current_fate_stages") {result in
            if case .failure(let e)=result {model.errorMessage=AppFailure.classify(e)}
        }
        .confirmationDialog("Confirm progress change",isPresented:$confirm,titleVisibility:.visible,presenting:action) { a in
            Button(a.title,role:.destructive) {
                switch a {
                case .reset:model.setAll(0)
                case .max:model.setAll(6)
                case .imported(let p):model.commit(p)
                }
            }
        } message:{_ in Text("This changes all saved achievement stages.")}
    }
}

private struct FateDetailView:View {
    @ObservedObject var model:FateViewModel
    let fate:Fate
    private var st:Int {model.calculator.stage(fate,model.progress)}
    var body:some View {
        List {
            if GameText.name(fate.name, key: "fate_group_\(fate.group)") != fate.name {
                Text(verbatim:fate.name).font(.caption).foregroundStyle(.secondary)
            }
            if let error=model.errorMessage {Text(verbatim: error.message).foregroundStyle(PalmonTheme.amber).textSelection(.enabled)}
            Section {
                InputHelpRow("Current stage", topic: .currentFate) {
                    Picker("Current stage",selection:Binding(get:{st},set:{model.setStage(fate,$0)})) {
                        Text("Not activated").tag(0)
                        ForEach(1...6,id:\.self) { Text(verbatim:stageLabel($0)).tag($0) }
                    }.disabled(model.storageBlocked)
                }
                if st==0 {Text("Activation at stage I is free once all required Palmon and conditions are met.").font(.caption).foregroundStyle(.secondary)}
            }.palmonRows()
            Section("Required Palmon") {
                ForEach(Array(fate.heroes.enumerated()),id:\.offset) { _,hero in
                    AdaptiveValueRow {
                        HStack {
                            CatalogIcon(folder: "palmon_icons", asset: String(hero.id), size: 52, fallback: "pawprint")
                            VStack(alignment: .leading) {
                                Text(verbatim:GameText.name(hero.name, key: "hero_\(hero.id)"))
                                if GameText.name(hero.name, key: "hero_\(hero.id)") != hero.name {
                                    Text(verbatim:hero.name).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    } trailing: {
                        if hero.evo>0 {
                            LabeledContent("Evolution",value:hero.evo.formatted(.number.locale(AppText.locale)))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }.palmonRows()
            Section("Requirements") {
                if fate.baseLevel>0 {LabeledContent("Camp level",value:fate.baseLevel.formatted(.number.locale(AppText.locale)))}
                if fate.openDay>0 && fate.openDay<9999 {LabeledContent("Server day",value:fate.openDay.formatted(.number.locale(AppText.locale)))}
                if fate.seasonDay.count>=2 {LabeledContent("Season / day",value:"\(fate.seasonDay[0]) / \(fate.seasonDay[1])")}
                if fate.openDay>0 && fate.openDay<9999 && fate.seasonDay.count>=2 {Text("Server day or season/day condition.").font(.caption).foregroundStyle(.secondary)}
                if let req=fate.requiresFate {requirement(req)}
                if fate.baseLevel==0 && !(fate.openDay>0 && fate.openDay<9999) && fate.seasonDay.count<2 && fate.requiresFate==nil && !fate.hidden {Text("Available from start")}
                Text("Requirements are planning information, not a restriction on editing your saved progress.").font(.caption).foregroundStyle(.secondary)
            }.palmonRows()
            if let r=model.visibleSnapshot?.fates[String(fate.group)] {
                Section("Current bonus") {
                    LabeledContent("Achievement power") {ResourceAmountText(amount:r.power)}
                    if r.stats.isEmpty {Text("No achievement activated yet.").foregroundStyle(.secondary)}
                    else {FateStatsView(stats:r.stats)}
                }.palmonRows()
                Section("Remaining total") {
                    if st==0 {Text("Activate for free")}
                    else if st==6 {Text("Max stage reached").foregroundStyle(PalmonTheme.success)}
                    else if let cost=model.calculator.nextCost(fate,model.progress) {
                        LabeledContent("Next stage",value:stageLabel(st+1))
                        FateCostView(costs:[cost.item:cost.count])
                    }
                    if st<6 {
                        Text("Remaining to stage VI").font(.caption.bold())
                        FateCostView(costs:r.remaining)
                    }
                }.palmonRows()
            }
            Section("All stages") {
                ForEach(fate.levels,id:\.quality) { level in
                    DisclosureGroup {
                        LabeledContent("Achievement power") {ResourceAmountText(amount:level.power)}
                        ForEach(Array(level.stats.enumerated()),id:\.offset) { _,s in
                            FateStatRow(name:s.name,pct:s.pct,value:s.value)
                        }
                        if let cost=level.upgradeCost {
                            LabeledContent("Cost to next stage",value:stageLabel(level.quality+1))
                            FateCostView(costs:[cost.item:cost.count])
                        }
                        if let req=level.requiresFate {requirement(req)}
                    } label: {
                        HStack {
                            Text(verbatim:stageLabel(level.quality)).font(.headline)
                            if st==level.quality {Text("Current stage").font(.caption).foregroundStyle(PalmonTheme.success)}
                        }
                    }
                }
            }.palmonRows()
        }.palmonPage().tint(PalmonTheme.gold).navigationTitle(GameText.name(fate.name, key: "fate_group_\(fate.group)"))
    }
    private func requirement(_ req:FatePrerequisite)->some View {
        HStack {
            VStack(alignment:.leading) {
                Text(verbatim:GameText.name(req.name))
                LabeledContent("Required stage",value:stageLabel(FateCalculator.roman.firstIndex(of:req.stage) ?? 0)).font(.caption)
            }
            Spacer()
            Image(systemName:model.calculator.prerequisiteMet(req,model.progress) ? "checkmark.circle.fill" : "exclamationmark.circle")
                .foregroundStyle(model.calculator.prerequisiteMet(req,model.progress) ? PalmonTheme.success : PalmonTheme.amber)
                .accessibilityLabel(model.calculator.prerequisiteMet(req,model.progress) ? Text("Requirement met") : Text("Requirement not met"))
        }
    }
}
private struct FateCostView:View {
    let costs:ResourceAmounts
    var body:some View {
        ForEach(costs.keys.sorted(),id:\.self) { key in
            AdaptiveValueRow {
                ResourceLabel(key: key)
            } trailing: {
                ResourceAmountText(amount: costs[key, default: 0]).foregroundStyle(.secondary)
            }
        }
    }
}
private struct FateStatsView:View {
    let stats:ResourceAmounts
    var body:some View {
        ForEach(stats.keys.sorted(),id:\.self) { key in
            let pct=key.hasSuffix("|%")
            FateStatRow(name:pct ? String(key.dropLast(2)) : key,pct:pct,value:stats[key,default:0])
        }
    }
}
private struct FateStatRow:View {
    let name:String
    let pct:Bool
    let value:Int64
    var body:some View {
        LabeledContent {
            if pct {
                Text(verbatim:(Double(value)/100).formatted(.number.precision(.fractionLength(2)).locale(AppText.locale))+"%").monospacedDigit()
            } else {
                HStack(spacing:1) {Text(verbatim:"+");ResourceAmountText(amount:value)}
            }
        } label:{Text(verbatim:GameText.name(name))}
    }
}
