import SwiftUI
import UniformTypeIdentifiers
import PalmonCore

/// A generation token binds calculator writes to one loaded session, even
/// when switching back to the same profile or restoring the same UUID.
@MainActor
final class ProfileManager: ObservableObject {
    struct Session {
        let id: UUID
        let technology: TechnologyViewModel
        let buildings: BuildingViewModel
        let achievements: FateViewModel
    }

    @Published private(set) var catalog: PalmonCatalog
    private let store: ProfileLibraryStore?
    @Published private(set) var library: ProfileLibrary?
    @Published private(set) var session: Session?
    @Published var errorMessage: AppFailure?

    @Published private(set) var updateState: CatalogUpdateState
    @Published private(set) var updateBusy = false
    @Published private(set) var updateStatus: LocalizedStringKey?
    @Published private(set) var updateError: AppFailure?
    @Published var automaticUpdates: Bool = UserDefaults.standard.object(forKey: "automaticCatalogUpdates") as? Bool ?? true {
        didSet { UserDefaults.standard.set(automaticUpdates, forKey: "automaticCatalogUpdates") }
    }
    private let updateStore: CatalogUpdateStore

    init(catalog: PalmonCatalog, updateState: CatalogUpdateState, updateStore: CatalogUpdateStore, recovered: Bool) {
        self.catalog = catalog
        self.updateState = updateState
        self.updateStore = updateStore
        store = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first.map {
            ProfileLibraryStore(directory: $0.appendingPathComponent("PalmonTools", isDirectory: true))
        }
        if recovered { updateStatus = "Recovered offline catalog" }
        do {
            guard let store else { throw CocoaError(.fileNoSuchFile) }
            let state = try store.loadOrMigrate(defaultName: AppText.string("Default profile"), catalog: catalog)
            library = state
            rebuildSession()
        } catch { errorMessage = AppFailure.classify(error) }
    }

    /// Revalidate the latest profiles immediately before changing the catalog.
    /// No profile write is required for an update or rollback.
    private func applyCatalog(_ state: CatalogUpdateState, catalog candidate: PalmonCatalog) throws {
        guard let store else { throw ProfileError.invalidLibrary }
        let currentLibrary: ProfileLibrary
        if let library { currentLibrary = library }
        else {
            // Recover from a previously unavailable/incompatible catalog without
            // overwriting saved progress or silently re-migrating legacy files.
            let size = try store.fileURL.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
            guard size <= ProfileLibraryStore.maxBytes else { throw ProfileError.oversizedBackup }
            currentLibrary = try store.decodeBackup(Data(contentsOf: store.fileURL))
        }
        try currentLibrary.verifyCompatibility(with: candidate)
        try updateStore.save(state)
        catalog = candidate
        updateState = state
        library = currentLibrary
        errorMessage = nil
        rebuildSession()
    }

    func checkForCatalogUpdate(manual: Bool) async {
        guard !updateBusy else { return }
        updateBusy = true; updateError = nil
        defer { updateBusy = false }
        do {
            let client = CatalogUpdateClient()
            let manifest = try await client.manifest()
            guard manifest.release > updateState.current.manifest.release,
                  manual || manifest.release > updateState.highestRelease else {
                updateStatus = manifest.release > updateState.current.manifest.release ? "Newer catalog deferred" : "Catalog is up to date"
                return
            }
            let snapshot = try await client.download(manifest)
            let candidate = try await Task.detached(priority: .utility) { try snapshot.validatedCatalog() }.value
            try Task.checkCancellation()
            guard manual || automaticUpdates else { updateStatus = nil; return }
            let next = try updateState.installing(snapshot, allowRetry: manual)
            try applyCatalog(next, catalog: candidate)
            updateStatus = "Catalog updated"
        } catch {
            if !Task.isCancelled {
                updateStatus = "Offline catalog retained"
                // The localized status is always shown; technical details help diagnose a manual check.
                if manual { updateError = AppFailure.classify(error) }
            }
        }
    }

    func rollbackCatalog() {
        guard !updateBusy else { return }
        updateError = nil
        do {
            let next = try updateState.rollingBack()
            let candidate = try next.current.validatedCatalog()
            try applyCatalog(next, catalog: candidate)
            updateStatus = "Previous catalog restored"
        } catch { updateError = AppFailure.classify(error) }
    }

    private func rebuildSession() {
        guard let profile = library?.active else { session = nil; return }
        let generation = UUID()
        let technology = TechnologyViewModel(catalog: catalog.technology, initial: profile.technology) { [weak self] value in
            guard let self else { throw ProfileError.staleSession }
            try self.persist(generation) { $0.technology = value }
        }
        let buildings = BuildingViewModel(instances: catalog.buildingInstances, technologyLevels: profile.technology.levels, initial: profile.buildings) { [weak self] value in
            guard let self else { throw ProfileError.staleSession }
            try self.persist(generation) { $0.buildings = value }
        }
        let achievements = FateViewModel(catalog: catalog.fates, initial: profile.achievements) { [weak self] value in
            guard let self else { throw ProfileError.staleSession }
            try self.persist(generation) { $0.achievements = value }
        }
        session = Session(id: generation, technology: technology, buildings: buildings, achievements: achievements)
    }

    private func persist(_ generation: UUID, update: (inout PlayerProfile) -> Void) throws {
        guard session?.id == generation, var state = library, let store,
              let index = state.profiles.firstIndex(where: { $0.id == state.activeID }) else { throw ProfileError.staleSession }
        let previousResearch = state.profiles[index].technology.levels
        update(&state.profiles[index])
        try store.save(state)
        library = state
        let currentResearch = state.profiles[index].technology.levels
        if previousResearch != currentResearch {
            session?.buildings.refresh(currentResearch)
        }
    }

    private func change(rebuild: Bool = false, _ update: (inout ProfileLibrary) throws -> Void) {
        do {
            guard var state = library, let store else { throw ProfileError.invalidLibrary }
            try update(&state)
            try store.save(state)
            let changed = state.activeID != library?.activeID
            library = state
            if rebuild || changed { rebuildSession() }
            errorMessage = nil
        } catch { errorMessage = AppFailure.classify(error) }
    }

    func create(_ name: String) { change { try $0.create(name: name) } }
    func rename(_ id: UUID, name: String) { change { try $0.rename(id, name: name) } }
    func activate(_ id: UUID) { change { try $0.activate(id) } }
    func delete(_ id: UUID) { change { try $0.delete(id) } }

    func exportBackup() throws -> Data {
        guard let library, let store else { throw ProfileError.invalidLibrary }
        return try store.encodeBackup(library)
    }

    func readBackup(_ url: URL) throws -> ProfileLibrary {
        guard let store else { throw ProfileError.invalidLibrary }
        let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
        guard size <= ProfileLibraryStore.maxBytes else { throw ProfileError.oversizedBackup }
        let state = try store.decodeBackup(Data(contentsOf: url))
        try state.verifyCompatibility(with: catalog)
        return state
    }

    func restore(_ state: ProfileLibrary) {
        do {
            guard let store else { throw ProfileError.invalidLibrary }
            try state.verifyCompatibility(with: catalog)
            let pruned = try store.restore(state)
            library = state
            rebuildSession()
            errorMessage = pruned ? nil : AppFailure(key: "Profiles restored. Older recovery copies could not be safely removed.")
        } catch { errorMessage = AppFailure.classify(error) }
    }

    func clearRecoveryCopies() {
        do {
            guard library != nil, let store else { throw ProfileError.invalidLibrary }
            try store.clearRecoveryCopies()
            errorMessage = nil
        } catch {
            errorMessage = AppFailure(key: "Recovery copies could not be completely cleared.")
        }
    }
}

private struct ProfileBackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data
    init(data: Data = Data()) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        guard let bytes = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        data = bytes
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}

struct ProfilesView: View {
    @ObservedObject var manager: ProfileManager
    @State private var draft = ""
    @State private var renaming: UUID?
    @State private var naming = false
    @State private var deleting: PlayerProfile?
    @State private var confirmDelete = false
    @State private var importing = false
    @State private var exporting = false
    @State private var document = ProfileBackupDocument()
    @State private var pendingBackup: ProfileLibrary?
    @State private var confirmRestore = false
    @State private var confirmClearRecovery = false

    var body: some View {
        List {
            if let error = manager.errorMessage {
                Section { Text(verbatim: error.message).foregroundStyle(PalmonTheme.amber).textSelection(.enabled) }.palmonRows()
            }
            if let library = manager.library {
                Section("Local profiles") {
                    ForEach(library.profiles) { profile in
                        HStack {
                            Button {
                                manager.activate(profile.id)
                            } label: {
                                HStack {
                                    Image(systemName: "person.crop.circle.fill").foregroundStyle(PalmonTheme.accent).font(.title2).accessibilityHidden(true)
                                    Text(verbatim: profile.name).foregroundStyle(.primary)
                                    Spacer()
                                    if library.activeID == profile.id {
                                        Image(systemName: "checkmark.circle.fill").foregroundStyle(PalmonTheme.accent)
                                            .accessibilityLabel(Text("Active profile"))
                                    }
                                }
                            }.buttonStyle(.plain)
                            Menu {
                                Button("Rename profile", systemImage: "pencil") {
                                    draft = profile.name; renaming = profile.id; naming = true
                                }
                                Button(role: .destructive) {
                                    deleting = profile; confirmDelete = true
                                } label: { Label("Delete profile", systemImage: "trash") }.disabled(library.profiles.count <= 1)
                            } label: {
                                Image(systemName: "ellipsis.circle")
                                    .frame(minWidth: 44, minHeight: 44)
                                    .contentShape(Rectangle())
                                    .accessibilityLabel(Text("Profile actions"))
                            }
                        }
                    }
                    Button("Create profile", systemImage: "plus.circle") {
                        draft = ""; renaming = nil; naming = true
                    }.disabled(library.profiles.count >= 100)
                }.palmonRows()
            }
            Section("Backup") {
                Button("Export profile backup", systemImage: "square.and.arrow.up") {
                    do { document = ProfileBackupDocument(data: try manager.exportBackup()); exporting = true }
                    catch { manager.errorMessage = AppFailure.classify(error) }
                }.disabled(manager.library == nil)
                Button("Restore profile backup", systemImage: "square.and.arrow.down") { importing = true }
                Text("A backup contains all local profiles, progress, targets and modifiers. Restore replaces the current profile library.").font(.caption).foregroundStyle(.secondary)
                Button(role: .destructive) {
                    confirmClearRecovery = true
                } label: {
                    Label("Clear recovery copies", systemImage: "trash")
                }.disabled(manager.library == nil)
                Text("Recovery copies may contain deleted profiles. Clear them to remove local restore and migration copies. Current profiles and exported backups are kept.")
                    .font(.caption).foregroundStyle(.secondary)
            }.palmonRows()
        }
        .palmonPage()
        .navigationTitle("Profiles")
        .alert(renaming == nil ? Text("Create profile") : Text("Rename profile"), isPresented: $naming) {
            TextField("Profile name", text: $draft)
            Button("Cancel", role: .cancel) {}
            Button("Save") {
                if let renaming { manager.rename(renaming, name: draft) }
                else { manager.create(draft) }
            }.disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || draft.count > 80)
        }
        .confirmationDialog("Delete profile", isPresented: $confirmDelete, titleVisibility: .visible, presenting: deleting) { profile in
            Button("Delete profile", role: .destructive) { manager.delete(profile.id) }
            Button("Cancel", role: .cancel) {}
        } message: { profile in Text(verbatim: profile.name) }
        .confirmationDialog("Clear local recovery copies?", isPresented: $confirmClearRecovery, titleVisibility: .visible) {
            Button("Clear recovery copies", role: .destructive) { manager.clearRecoveryCopies() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Recovery copies may contain deleted profiles. Clear them to remove local restore and migration copies. Current profiles and exported backups are kept.")
        }
        .fileExporter(isPresented: $exporting, document: document, contentType: .json, defaultFilename: "palmontools-profiles") { result in
            if case .failure(let error) = result { manager.errorMessage = AppFailure.classify(error) }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            do {
                let url = try result.get()
                let access = url.startAccessingSecurityScopedResource()
                defer { if access { url.stopAccessingSecurityScopedResource() } }
                pendingBackup = try manager.readBackup(url)
                confirmRestore = true
            } catch { manager.errorMessage = AppFailure.classify(error) }
        }
        .confirmationDialog("Replace all local profiles?", isPresented: $confirmRestore, titleVisibility: .visible) {
            Button("Restore profile backup", role: .destructive) {
                if let pendingBackup { manager.restore(pendingBackup) }
                pendingBackup = nil
            }
            Button("Cancel", role: .cancel) { pendingBackup = nil }
        } message: {
            Text("A recovery copy of the previous profile library is kept on this device before restore. After a successful restore, older restore copies are removed if the previous library was valid.")
        }
    }
}
