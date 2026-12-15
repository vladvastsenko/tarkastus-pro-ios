import SwiftUI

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
            switch draft.kind {
            case .waterproofing:
                ForEach(ProSchema.waterproofingGroups.indices, id: \.self) { i in
                    Section(ProSchema.waterproofingGroups[i].0) {
                        ProFieldList(keys: ProSchema.waterproofingGroups[i].1, kind: .waterproofing, values: $draft.projectFields)
                    }
                }
            case .firestop:
                Section("Firestop project") {
                    ProFieldList(keys: ProSchema.fireProject.filter { !["customer","site","inspector","notes","signature"].contains($0) }, kind: .firestop, values: $draft.projectFields)
                    Text(ProSchema.label("warning", kind: .firestop)).font(.footnote).foregroundStyle(.secondary)
                }
                Section("Firestop entries") {
                    ForEach($draft.fireEntries) { $entry in
                        NavigationLink("Firestop \(entry.number)") {
                            ProFireEntryEditor(entry: $entry)
                        }
                    }
                    Button("Add firestop") { draft.addFireEntry() }
                }
            case .moisture:
                Section("Measurement project") {
                    ProFieldList(keys: ProSchema.moistureProject.filter { !["customer","site","inspector","signature"].contains($0) }, kind: .moisture, values: $draft.projectFields)
                    Text(ProSchema.label("warning", kind: .moisture)).font(.footnote).foregroundStyle(.secondary)
                }
                Section("Measurement points") {
                    ForEach($draft.moisturePoints) { $point in
                        NavigationLink("Point \(point.number)") { ProPointEditor(point: $point) }
                    }
                    Button("Add point") { draft.addMoisturePoint() }
                }
            case .freeform:
                Section("Document") {
                    ProFieldList(keys: ["Title", "Content"], kind: .freeform, values: $draft.projectFields)
                }
            case .finalReport:
                Section("Source drafts") {
                    Text("Local draft references only. The final document is not generated yet.").font(.footnote)
                    ForEach(store.archive.drafts.filter { $0.id != draft.id && $0.kind != .finalReport }) { source in
                        Toggle(source.kind.title + " · " + source.site, isOn: Binding(
                            get: { draft.sourceReportIDs.contains(source.id) },
                            set: { selected in
                                draft.sourceReportIDs.removeAll { $0 == source.id }
                                if selected { draft.sourceReportIDs.append(source.id) }
                            }
                        ))
                    }
                }
            }
        }
        .navigationTitle(draft.kind.title)
        .toolbar { Button("Save draft") { if store.save(draft) { dismiss() } }.disabled(!store.available) }
    }
}

struct ProFieldList: View {
    let keys: [String]
    let kind: ProReportKind
    @Binding var values: [String: String]
    var body: some View {
        ForEach(keys.filter { !ProSchema.attachmentFields.contains($0) }, id: \.self) { key in
            VStack(alignment: .leading, spacing: 4) {
                Text(ProSchema.label(key, kind: kind)).font(.caption).foregroundStyle(.secondary)
                TextField(ProSchema.label(key, kind: kind), text: Binding(
                    get: { values[key] ?? "" }, set: { values[key] = $0 }
                ), axis: .vertical)
                .accessibilityLabel(ProSchema.label(key, kind: kind))
            }
        }
    }
}

struct ProFireEntryEditor: View {
    @Binding var entry: ProEvidenceEntry
    var body: some View {
        Form {
            Section("Documented evidence") {
                ProFieldList(keys: ProSchema.fireEntry.filter { $0 != "result" }, kind: .firestop, values: $entry.values)
            }
            Section("Inspection status") {
                Text("Draft only — acceptance is disabled until technical evidence validation and attachment support are complete.")
                    .font(.footnote)
                Text(ProSchema.label("pending", kind: .firestop))
            }
        }
        .navigationTitle("Firestop \(entry.number)")
    }
}

struct ProPointEditor: View {
    @Binding var point: ProMeasurementPoint
    var body: some View {
        Form {
            Section("Point details") {
                ProFieldList(keys: ProSchema.moisturePoint, kind: .moisture, values: $point.values)
            }
            Section("Readings") {
                ForEach($point.readings) { $reading in
                    NavigationLink("Reading \(reading.number)") { ProReadingEditor(reading: $reading) }
                }
                Button("Add repeat measurement") { point.addReading() }
            }
        }
        .navigationTitle("Point \(point.number)")
    }
}

struct ProReadingEditor: View {
    @Binding var reading: ProEvidenceEntry
    private var method: String { reading.values["method"] ?? "surface" }
    private var unit: String { reading.values["unit"] ?? "index" }
    var body: some View {
        Form {
            Section("Method and unit") {
                Picker("Method", selection: Binding(get: { method }, set: { value in
                    // Changing methods is allowed only before evidence has been entered.
                    reading.values["method"] = value
                    reading.values["unit"] = ProSchema.units(for: value).first ?? ""
                })) {
                    ForEach(ProSchema.moistureMethods, id: \.self) { Text(ProSchema.label($0, kind: .moisture)).tag($0) }
                }.disabled(hasEvidence)
                Picker("Unit", selection: Binding(get: { unit }, set: { reading.values["unit"] = $0 })) {
                    ForEach(ProSchema.units(for: method), id: \.self) { Text(ProSchema.label($0, kind: .moisture)).tag($0) }
                }.disabled(hasEvidence)
                if hasEvidence { Text("Add a new reading to change the method or unit.").font(.footnote) }
            }
            Section("Measurement evidence") {
                ProFieldList(keys: ProSchema.moistureReading.filter { !["method","unit","reviewed"].contains($0) }, kind: .moisture, values: $reading.values)
            }
            Section {
                Text(ProSchema.label("warning", kind: .moisture)).font(.footnote)
                Text("No automatic limit comparison or suitability decision is enabled.").font(.footnote)
            }
        }
        .navigationTitle("Reading \(reading.number)")
    }
    private var hasEvidence: Bool {
        reading.values.contains { key, value in !["method","unit"].contains(key) && !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }
}
