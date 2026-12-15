import SwiftUI
import GoogleSignIn

@MainActor
final class ProStore: ObservableObject {
    @Published private(set) var archive = ProArchive()
    @Published private(set) var available = false
    @Published var error: String?
    @Published private(set) var preferences = ProPreferences()
    @Published private(set) var preferencesAvailable = false
    private let file = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("TarkastusPro", isDirectory: true).appendingPathComponent("drafts.json")

    init() {
        do { preferences = try ProPreferences.load(); preferencesAvailable = true }
        catch { self.error = "Unable to load personal settings. Existing settings have not been overwritten." }
        do { archive = try ProArchive.read(from: file); available = true }
        catch { self.error = "Unable to open the existing archive. No files have been overwritten." }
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
        do { try next.save(); preferences = next; return true }
        catch { self.error = error.localizedDescription; return false }
    }

    func save(_ draft: ProDraft) -> Bool {
        guard available else { return false }
        var next = archive
        var updated = draft
        updated.modifiedAt = Date()
        next.upsert(updated)
        do { try next.write(to: file); archive = next; return true }
        catch { self.error = error.localizedDescription; return false }
    }
}

@main
struct TarkastusProApp: App {
    @StateObject private var store = ProStore()
    var body: some Scene {
        WindowGroup {
            ProLanguageGate(personalName: store.preferences.profile.firstName) {
            NavigationStack {
                List {
                    Section {
                        Text("Development build — local drafts only. Technical validation and final PDFs are not yet available.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    Section("New report") {
                        ForEach(ProReportKind.allCases) { kind in
                            NavigationLink(kind.title) { ProDraftEditor(draft: store.newDraft(kind)) }
                        }
                    }.disabled(!store.available)
                    Section("Documents and cloud") {
                        NavigationLink("Shared PDFs") { ProSharedPDFView() }
                        NavigationLink("Google Drive") { ProDriveView() }
                    }
                    Section("Saved drafts") {
                        ForEach(store.archive.drafts) { draft in
                            NavigationLink {
                                ProDraftEditor(draft: draft)
                            } label: {
                                VStack(alignment: .leading) {
                                    Text(draft.kind.title)
                                    Text(draft.site.isEmpty ? "Untitled site" : draft.site).font(.caption)
                                }
                            }
                        }
                    }
                }
                .scrollContentBackground(.hidden)
                .background(Color(red: 1, green: 0.96, blue: 0.91))
                .navigationTitle("Pro")
                .toolbar {
                    ToolbarItem(placement: .principal) { Image("ProHeaderIcon").resizable().scaledToFit().frame(width: 36, height: 36).accessibilityLabel("Tarkastus Pro") }
                    ToolbarItem(placement: .navigationBarTrailing) {
                        NavigationLink { ProSettingsView(preferences: store.preferences) } label: { Image(systemName: "gearshape") }.disabled(!store.preferencesAvailable)
                    }
                }
                .tint(.orange)
                .environmentObject(store)
                .alert("Archive error", isPresented: Binding(get: { store.error != nil }, set: { if !$0 { store.error = nil } })) {
                    Button("OK") { store.error = nil }
                } message: { Text(store.error ?? "") }
            }
            }
            .onOpenURL { url in if ProDriveConfig.enabled { _ = GIDSignIn.sharedInstance.handle(url) } }
        }
    }
}

