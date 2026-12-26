import SwiftUI
import GoogleSignIn

@MainActor
final class ProStore: ObservableObject {
    @Published private(set) var archive = ProArchive()
    @Published private(set) var available = false
    @Published var error: String?
    @Published private(set) var preferences = ProPreferences()
    @Published private(set) var preferencesAvailable = false
    init() {
        do {
            let state = try ProLocalState.load()
            archive = state.archive; preferences = state.preferences
            available = true; preferencesAvailable = true
        } catch { self.error = "Unable to load existing data. No files have been overwritten." }
    }

    func restoreBackup(_ data: Data) throws {
        guard available, preferencesAvailable else { throw CocoaError(.fileReadCorruptFile) }
        let next = try ProLocalState.restore(data, current: ProLocalState(version: 1, archive: archive, preferences: preferences))
        archive = next.archive
        preferences = next.preferences
    }

    func newDraft(_ kind: ProReportKind) -> ProDraft {
        var draft = ProDraft(kind: kind)
        draft.pdfOptions = preferences.pdf
        draft.profileSnapshot = preferences.profile
        draft.inspector = preferences.profile.displayName
        return draft
    }

    func savePreferences(_ next: ProPreferences) -> Bool {
        guard preferencesAvailable else { return false }
        do { try ProLocalState(version: 1, archive: archive, preferences: next).save(); preferences = next; return true }
        catch { self.error = error.localizedDescription; return false }
    }

    func remove(_ id: UUID) {
        guard available else { return }
        var next = archive
        do {
            try next.remove(id)
            try ProLocalState(version: 1, archive: next, preferences: preferences).save()
            archive = next
        } catch { self.error = error.localizedDescription }
    }

    func save(_ draft: ProDraft) -> Bool {
        guard available else { return false }
        var next = archive
        var updated = draft
        updated.modifiedAt = Date()
        if updated.review != nil && !ProReviewPolicy.current(updated) { updated.review = nil }
        next.upsert(updated)
        do { try ProLocalState(version: 1, archive: next, preferences: preferences).save(); archive = next; return true }
        catch { self.error = error.localizedDescription; return false }
    }
}

@main
struct TarkastusProApp: App {
    @StateObject private var store = ProStore()
    @StateObject private var premium = ProPremium()
    @StateObject private var network = ProNetwork()
    @StateObject private var ads = ProAds()
    @Environment(\.scenePhase) private var phase
    @AppStorage("appLanguage") private var language = "en"
    @State private var archiveQuery = ""
    @State private var archiveGrouped = false
    @State private var removingReport: ProDraft?
    @State private var confirmReportRemoval = false
    private var deleteLabel: String {
        let codes = ["fi","en","sv","nb","da","et","lv","lt","ru","de","fr","es","it","pl","nl","pt","cs","sk","hu","ro","bg","hr","sl","el","uk"]
        let labels = ["Poista","Delete","Ta bort","Slett","Slet","Kustuta","Dzēst","Pašalinti","Удалить","Löschen","Supprimer","Eliminar","Elimina","Usuń","Verwijderen","Eliminar","Odstranit","Odstrániť","Törlés","Șterge","Изтрий","Izbriši","Izbriši","Διαγραφή","Видалити"]
        return labels[codes.firstIndex(of: language) ?? 1]
    }
    private var matchedDrafts: [ProDraft] {
        store.archive.drafts.filter { ProReportSearch.matches(archiveQuery, draft: $0, title: ProL10n.title($0.kind, language: language)) }
    }
    var body: some Scene {
        WindowGroup {
            ProBiometricGate {
            ProLanguageGate(personalName: store.preferences.profile.firstName) {
            ProNetworkGate {
            NavigationStack {
                List {
                    Section {
                        Text("Development build — reviewed observation PDFs available. No automatic technical approval.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    Section("New report") {
                        ForEach(ProReportKind.allCases) { kind in
                            NavigationLink(ProL10n.title(kind)) { ProDraftEditor(draft: store.newDraft(kind)).environmentObject(store) }
                                .accessibilityIdentifier("new-report-" + kind.rawValue)
                        }
                    }.disabled(!store.available)
                    Section {
                        NavigationLink { ProPremiumView() } label: {
                            Label(premium.hasPremium ? "Premium" : "Free", systemImage: premium.hasPremium ? "crown.fill" : "crown")
                        }
                    }
                    Section("Documents and cloud") {
                        NavigationLink("Shared PDFs") { ProSharedPDFView() }
                        NavigationLink("Google Drive") { ProDriveView().environmentObject(store) }
                    }
                    Section("Saved drafts") {
                        ProGroupedReports(drafts: matchedDrafts, language: language, grouped: $archiveGrouped) { draft in
                            NavigationLink {
                                ProDraftEditor(draft: draft).environmentObject(store)
                            } label: {
                                VStack(alignment: .leading) {
                                    Text(ProL10n.title(draft.kind))
                                    Text(draft.site.isEmpty ? "Untitled site" : draft.site).font(.caption)
                                }
                            }
                            .accessibilityIdentifier("saved-report-" + draft.id.uuidString)
                            .accessibilityLabel(ProL10n.title(draft.kind) + " · " + draft.site)
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) { removingReport = draft; confirmReportRemoval = true } label: {
                                    Label(deleteLabel, systemImage: "trash")
                                }.disabled(!store.archive.canRemove(draft.id))
                            }
                        }
                    }
                }
                .searchable(text: $archiveQuery, prompt: Text(ProReportSearch.title(language)))
                .confirmationDialog(deleteLabel + "?", isPresented: $confirmReportRemoval, titleVisibility: .visible) {
                    Button(deleteLabel, role: .destructive) {
                        if let draft = removingReport, premium.hasPremium || network.status == .online { store.remove(draft.id) }
                        removingReport = nil
                    }
                    Button("Cancel", role: .cancel) { removingReport = nil }
                } message: { Text(removingReport.map { ProL10n.title($0.kind) + " · " + $0.site } ?? "") }
                .safeAreaInset(edge: .bottom) {
                    if ProAds.allowed(premium, network) && ads.ready { ProTestBanner().frame(width: 320, height: 50) }
                }
                .onAppear {
                    Task { await ads.showPending(premium: premium, network: network) }
                }
                .scrollContentBackground(.hidden)
                .background(ProBrand.canvas)
                .toolbarBackground(ProBrand.header, for: .navigationBar)
                .toolbarBackground(.visible, for: .navigationBar)
                .navigationTitle("Pro")
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) { Image("ProHeaderIcon").resizable().scaledToFit().frame(width: 32, height: 32).accessibilityLabel("Tarkastus Pro") }
                    ToolbarItem(placement: .navigationBarTrailing) {
                        NavigationLink { ProSettingsView(preferences: store.preferences).environmentObject(store) } label: { Image(systemName: "gearshape") }.disabled(!store.preferencesAvailable)
                            .accessibilityIdentifier("pro-settings")
                    }
                }
                .tint(ProBrand.accent)
                .alert("Archive error", isPresented: Binding(get: { store.error != nil }, set: { if !$0 { store.error = nil } })) {
                    Button("OK") { store.error = nil }
                } message: { Text(store.error ?? "") }
            }
            }
            }
            }
            // Put dependencies above all navigation and modal roots, not just the list.
            .environmentObject(store)
            .environmentObject(premium)
            .environmentObject(network)
            .environmentObject(ads)
            .task { await premium.start() }
            .task(id: ProAds.allowed(premium, network)) {
                if ProAds.allowed(premium, network) { await ads.prepare(premium: premium, network: network) }
            }
            .onChange(of: phase) { value in if value == .active { Task { await premium.refresh() } } }
            .onOpenURL { url in if ProDriveConfig.enabled { _ = GIDSignIn.sharedInstance.handle(url) } }
        }
    }
}

