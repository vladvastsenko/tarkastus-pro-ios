import SwiftUI

@MainActor
final class ProStore: ObservableObject {
    @Published private(set) var archive = ProArchive()
    @Published private(set) var available = false
    @Published var error: String?
    private let file = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("TarkastusPro", isDirectory: true).appendingPathComponent("drafts.json")

    init() {
        do { archive = try ProArchive.read(from: file); available = true }
        catch { self.error = "Unable to open the existing archive. No files have been overwritten." }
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
            NavigationStack {
                List {
                    Section {
                        Text("Development build — local drafts only. Technical validation and final PDFs are not yet available.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    Section("New report") {
                        ForEach(ProReportKind.allCases) { kind in
                            NavigationLink(kind.title) { ProDraftEditor(draft: ProDraft(kind: kind)) }
                        }
                    }.disabled(!store.available)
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
                .navigationTitle("Tarkastus Pro")
                .tint(.orange)
                .environmentObject(store)
                .alert("Archive error", isPresented: Binding(get: { store.error != nil }, set: { if !$0 { store.error = nil } })) {
                    Button("OK") { store.error = nil }
                } message: { Text(store.error ?? "") }
            }
        }
    }
}

struct ProDraftEditor: View {
    @EnvironmentObject private var store: ProStore
    @Environment(\.dismiss) private var dismiss
    @State var draft: ProDraft

    var body: some View {
        Form {
            Section("Project") {
                TextField("Customer", text: $draft.customer)
                TextField("Site", text: $draft.site)
                TextField("Inspector", text: $draft.inspector)
                TextField("Notes", text: $draft.notes, axis: .vertical)
            }
            if draft.kind == .firestop {
                Section("Firestop entries") {
                    ForEach($draft.fireEntries) { $entry in
                        VStack(alignment: .leading) {
                            Text("Entry \(entry.number)")
                            TextField("Location", text: Binding(get: { entry.values["location"] ?? "" }, set: { entry.values["location"] = $0 }))
                        }
                    }
                    Button("Add entry") { draft.addFireEntry() }
                }
            }
            if draft.kind == .moisture {
                Section("Measurement points") {
                    ForEach($draft.moisturePoints) { $point in
                        VStack(alignment: .leading) {
                            Text("Point \(point.number)")
                            TextField("Location", text: Binding(get: { point.values["location"] ?? "" }, set: { point.values["location"] = $0 }))
                            Text("Readings: \(point.readings.count)").font(.caption)
                            Button("Add reading") { point.addReading() }
                        }
                    }
                    Button("Add point") { draft.addMoisturePoint() }
                }
            }
        }
        .navigationTitle(draft.kind.title)
        .toolbar { Button("Save draft") { if store.save(draft) { dismiss() } }.disabled(!store.available) }
    }
}
