import SwiftUI
import PDFKit
import UniformTypeIdentifiers
import UIKit

struct ProDraftEditor: View {
    @AppStorage("appLanguage") private var language = "en"
    @EnvironmentObject private var store: ProStore
    @EnvironmentObject private var premium: ProPremium
    @EnvironmentObject private var network: ProNetwork
    @EnvironmentObject private var ads: ProAds
    @Environment(\.dismiss) private var dismiss
    @State var draft: ProDraft
    @State private var draftPreview: PDFDocument?
    @State private var previewError: String?
    @State private var exportDocument = ProDraftPDFDocument()
    @State private var exportingDraft = false
    @State private var exportName = ""
    @State private var exportNotice: String?
    @State private var confirmFinalExport = false
    @State private var confirmReview = false
    @State private var finalURL: URL?
    @State private var sharingReport: ProFinishedPDFShare?
    @State private var lastPersistedDraft: ProDraft?
    @State private var sourcesGrouped = false

    private var collectionCandidates: [ProDraft] {
        store.archive.drafts.filter { $0.id != draft.id && $0.kind != .finalReport }
    }

    var body: some View {
        Form {
            Section("Project") {
                TextField("Customer", text: $draft.customer)
                    .textInputAutocapitalization(.never).autocorrectionDisabled().accessibilityIdentifier("report-client-field")
                TextField("Site", text: $draft.site)
                    .textInputAutocapitalization(.never).autocorrectionDisabled().accessibilityIdentifier("report-site-field")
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
                Section("Consumption calculation") {
                    ProConsumptionView(fields: draft.projectFields, surface: "wall", title: "Walls")
                    ProConsumptionView(fields: draft.projectFields, surface: "floor", title: "Floor")
                    Text("Use the same unit (kg or l) for the total and the manufacturer rate. Arithmetic only; no automatic approval.").font(.footnote)
                }
                Section("Materials") {
                    ProMaterialsEditor(materials: Binding(get: { draft.materials ?? [] }, set: { draft.materials = $0 }))
                }
            case .firestop:
                Section("Firestop project") {
                    ProFieldList(keys: ProSchema.fireProject.filter { !["customer","site","inspector","notes","signature"].contains($0) }, kind: .firestop, values: $draft.projectFields)
                    Text(ProTechnicalLanguage.label("warning", kind: .firestop, language: language)).font(.footnote).foregroundStyle(.secondary)
                }
                Section("Firestop entries") {
                    ForEach($draft.fireEntries) { $entry in
                        let id = entry.id
                        let title = ProL10n.text("Firestop") + " " + String(entry.number)
                        NavigationLink(title) {
                            ProFireEntryEditor(entry: $entry, site: draft.site, inspector: draft.inspector)
                        }
                        .modifier(ProConfirmedRemoval(title: title) { draft.removeFireEntry(id) })
                    }
                    Button("Add firestop") { draft.addFireEntry() }
                }
            case .moisture:
                Section("Measurement project") {
                    ProFieldList(keys: ProSchema.moistureProject.filter { !["customer","site","inspector","signature"].contains($0) }, kind: .moisture, values: $draft.projectFields)
                    Text(ProTechnicalLanguage.label("warning", kind: .moisture, language: language)).font(.footnote).foregroundStyle(.secondary)
                }
                Section("Measurement points") {
                    ForEach($draft.moisturePoints) { $point in
                        let id = point.id
                        let title = ProL10n.text("Point") + " " + String(point.number)
                        NavigationLink(title) { ProPointEditor(point: $point) }
                            .modifier(ProConfirmedRemoval(title: title) { draft.removeMoisturePoint(id) })
                    }
                    Button("Add point") { draft.addMoisturePoint() }
                }
            case .freeform:
                Section("Document") {
                    ProFieldList(keys: ["Title", "Content"], kind: .freeform, values: $draft.projectFields)
                }
            case .finalReport:
                Section("Source drafts") {
                    Text("Select reviewed documents for this exact site. Confirm source versions before reviewing the collection.").font(.footnote)
                    ProGroupedReports(drafts: collectionCandidates, language: language, grouped: $sourcesGrouped) { source in
                        Toggle(ProL10n.title(source.kind) + " · " + (ProReportGroups.label(source.customer) ?? ProGroupWords.text(.noClient, language)) + " / " + source.site, isOn: Binding(
                            get: { draft.sourceReportIDs.contains(source.id) },
                            set: { selected in
                                guard !selected || ProReportGroups.newSourceMatches(source, target: draft) else { return }
                                draft.sourceReportIDs.removeAll { $0 == source.id }
                                draft.collectionSources = nil
                                draft.review = nil
                                if selected { draft.sourceReportIDs.append(source.id) }
                            }
                        ))
                        .disabled(!draft.sourceReportIDs.contains(source.id) && !ProReportGroups.newSourceMatches(source, target: draft))
                        .accessibilityIdentifier("source-report-" + source.id.uuidString)
                    }
                    Button("Confirm source versions") {
                        do {
                            guard collectionCandidates.filter({ draft.sourceReportIDs.contains($0.id) }).allSatisfy({
                                ProReportGroups.newSourceMatches($0, target: draft)
                            }) else {
                                previewError = "Each new source selection must match the client and site."
                                return
                            }
                            draft.collectionSources = try ProCollection.select(draft, sources: store.archive.drafts)
                            draft.review = nil
                        } catch { previewError = error.localizedDescription }
                    }.disabled(draft.sourceReportIDs.isEmpty)
                    if (try? ProCollection.resolve(draft, sources: store.archive.drafts)) != nil {
                        Label("Source versions confirmed", systemImage: "checkmark.circle")
                    }
                }
            }
            Section("Draft PDF") {
                Picker("PDF technical language", selection: $draft.pdfLanguage) {
                    ForEach(AppLanguage.allCases) { item in Text(item.flag + "  " + item.name).tag(item.rawValue) }
                }
                NavigationLink("PDF layout") {
                    Form { ProPDFOptionsForm(options: Binding(get: { draft.pdfOptions ?? ProPDFOptions() }, set: { draft.pdfOptions = $0 })) }
                        .navigationTitle("PDF layout")
                }
                Button("Preview draft PDF") {
                    do {
                        let data = try ProDraftPDF.render(draft, sources: store.archive.drafts)
                        guard let document = PDFDocument(data: data) else { throw CocoaError(.fileReadCorruptFile) }
                        draftPreview = document
                    } catch { previewError = error.localizedDescription }
                }
                Button("Save draft PDF to Files") {
                    do {
                        let data = try ProDraftPDF.render(draft, sources: store.archive.drafts)
                        guard let pdf = PDFDocument(data: data), !pdf.isLocked, pdf.pageCount > 0 else { throw CocoaError(.fileReadCorruptFile) }
                        exportDocument = ProDraftPDFDocument(data: data)
                        exportName = "DRAFT-TarkastusPro-" + UUID().uuidString.lowercased()
                        exportingDraft = true
                    } catch { previewError = error.localizedDescription }
                }
                Text("Drafts are marked on every page and are not added to the shared PDF archive. Technical labels follow the PDF language; other headings may remain English.").font(.footnote)
                if let exportNotice { Text(exportNotice).font(.footnote) }
                if let previewError { Text(previewError).foregroundStyle(.red).font(.footnote) }
            }
            Section("Inspector review") {
                    Text("Review records your confirmation of this exact version. It does not certify compliance.")
                        .font(.footnote)
                    if let review = draft.review, ProReviewPolicy.current(draft) {
                        Label(review.inspector, systemImage: "checkmark.circle")
                        Text(review.date, style: .date)
                        Button("Remove review", role: .destructive) { draft.review = nil }
                    } else {
                        if draft.review != nil { Text("Report changed — review must be renewed.").foregroundStyle(.secondary) }
                        Button("Confirm review") { confirmReview = true }
                            .disabled(draft.inspector.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || draft.site.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
            Section("Finished PDF") {
                    Text("Save the documented observations, not an automatic technical approval. A handwritten signature is included only after review of this version.").font(.footnote)
                    let issues = ProFinalExport.issues(draft, sources: store.archive.drafts)
                    ForEach(Array(issues.enumerated()), id: \.offset) { _, issue in Text(issue).font(.caption).foregroundStyle(.secondary) }
                    Button(language == "ru" ? "Готовый PDF" : "Finished PDF options") { confirmFinalExport = true }
                        .accessibilityIdentifier("finished-pdf-options")
                        .disabled(!store.available || !issues.isEmpty)
                    if let finalURL {
                        NavigationLink(language == "ru" ? "Открыть сохранённый PDF" : "Open saved PDF") {
                            if let document = PDFDocument(url: finalURL), !document.isLocked {
                                ProPDFView(document: document).navigationTitle(finalURL.lastPathComponent)
                            } else { Text("Unreadable PDF") }
                        }
                    }
                }
            Section("Report attachments") {
                ProEvidenceEditor(files: $draft.evidenceFiles, kinds: [.photo, .plan, .signature])
                if draft.kind == .firestop || draft.kind == .moisture {
                    NavigationLink("Plan marks") { ProPlanEditor(draft: $draft) }
                        .disabled(draft.planTargets.isEmpty || !(draft.evidenceFiles ?? []).contains(where: { $0.kind == .plan }))
                }
            }
        }
        .confirmationDialog("Confirm review of this version?", isPresented: $confirmReview, titleVisibility: .visible) {
            Button("Confirm review") {
                do {
                    if draft.kind == .finalReport { _ = try ProCollection.resolve(draft, sources: store.archive.drafts) }
                    draft.review = try ProReviewPolicy.confirm(draft)
                }
                catch { previewError = error.localizedDescription }
            }
            Button("Cancel", role: .cancel) {}
        } message: { Text("You are confirming your review of the recorded content, not an automatic technical approval. Any change to the report or its files invalidates this confirmation.") }
        .confirmationDialog(language == "ru" ? "Готовый отчёт" : "Finished report", isPresented: $confirmFinalExport, titleVisibility: .visible) {
            Button(language == "ru" ? "Сохранить PDF" : "Save PDF") { finalize(share: false) }
            Button(language == "ru" ? "Поделиться отчётом" : "Share report") { finalize(share: true) }
            Button(language == "ru" ? "Отмена" : "Cancel", role: .cancel) {}
        } message: {
            Text(language == "ru"
                 ? "Сохранение создаёт копию в архиве на устройстве. Google Drive работает отдельно."
                 : "Save keeps a copy in the app archive on this device. Google Drive is separate.")
        }
        .sheet(item: $sharingReport, onDismiss: { sharingReport = nil }) { share in
            ProFinishedShareSheet(share: share) { sharingReport = nil }
        }
        .fileExporter(isPresented: $exportingDraft, document: exportDocument, contentType: .pdf, defaultFilename: exportName) { result in
            switch result {
            case .success: exportNotice = "Draft PDF saved."
            case .failure(let error): previewError = error.localizedDescription
            }
            exportDocument = ProDraftPDFDocument()
        }
        .sheet(isPresented: Binding(get: { draftPreview != nil }, set: { if !$0 { draftPreview = nil } })) {
            NavigationStack {
                Group { if let draftPreview { ProPDFView(document: draftPreview) } }
                    .navigationTitle("Draft PDF")
                    .toolbar { Button("Close") { draftPreview = nil } }
            }
        }
        .onChange(of: draft) { value in
            var snapshot = value
            // A removed plan or observation must not retain an orphaned pin.
            if let pins = snapshot.planPins, pins != snapshot.validPlanPins {
                snapshot.planPins = snapshot.validPlanPins
                draft.planPins = snapshot.planPins
            }
            if snapshot.review != nil && !ProReviewPolicy.current(snapshot) {
                snapshot.review = nil
                draft.review = nil
            }
            finalURL = nil
            // Save actual edits, not the initial opening of a new report.
            // Persist an already-entered edit even if the network has just dropped.
            if snapshot != lastPersistedDraft, store.save(snapshot) {
                lastPersistedDraft = snapshot
            }
        }
        .navigationTitle(ProL10n.title(draft.kind))
        .toolbar { Button("Save draft") { if store.save(draft) { dismiss() } }.disabled(!store.available) }
    }

    private func finalize(share: Bool) {
        do {
            guard premium.hasPremium || network.status == .online else { throw CocoaError(.fileWriteUnknown) }
            try ProFinalExport.validate(draft, sources: store.archive.drafts)
            let data = try ProDraftPDF.render(draft, sources: store.archive.drafts, finalizedRecord: true)
            guard let pdf = PDFDocument(data: data), !pdf.isLocked, pdf.pageCount > 0 else { throw CocoaError(.fileReadCorruptFile) }
            if share {
                sharingReport = try ProFinishedPDFShare.stage(data, name: ProFinalExport.name(draft))
                return
            }
            guard store.save(draft) else { throw CocoaError(.fileWriteUnknown) }
            let root = try ProSharedPDFArchive.directory()
            finalURL = try ProPDFExchangePolicy.storeSnapshot(data, name: ProFinalExport.name(draft), directory: root)
            ads.recordExport(premium: premium, network: network)
            exportNotice = "Finished PDF saved."
        } catch { previewError = error.localizedDescription }
    }
}

private struct ProFinishedShareSheet: UIViewControllerRepresentable {
    let share: ProFinishedPDFShare
    let close: () -> Void
    func makeCoordinator() -> ProFinishedPDFShare { share }
    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: [share.url], applicationActivities: nil)
        controller.completionWithItemsHandler = { _, _, _, _ in
            share.cleanUp()
            DispatchQueue.main.async { close() }
        }
        return controller
    }
    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
    static func dismantleUIViewController(_ controller: UIActivityViewController, coordinator: ProFinishedPDFShare) {
        coordinator.cleanUp()
    }
}

struct ProFieldList: View {
    @AppStorage("appLanguage") private var language = "en"
    let keys: [String]
    let kind: ProReportKind
    @Binding var values: [String: String]
    var body: some View {
        ForEach(keys.filter { !ProSchema.attachmentFields.contains($0) }, id: \.self) { key in
            VStack(alignment: .leading, spacing: 4) {
                Text(ProTechnicalLanguage.label(key, kind: kind, language: language)).font(.caption).foregroundStyle(.secondary)
                TextField(ProTechnicalLanguage.label(key, kind: kind, language: language), text: Binding(
                    get: { values[key] ?? "" }, set: { values[key] = $0 }
                ), axis: .vertical)
                .accessibilityLabel(ProTechnicalLanguage.label(key, kind: kind, language: language))
            }
        }
    }
}

struct ProFireEntryEditor: View {
    @AppStorage("appLanguage") private var language = "en"
    @EnvironmentObject private var premium: ProPremium
    @Binding var entry: ProEvidenceEntry
    let site: String
    let inspector: String
    var body: some View {
        Form {
            Section("Product") {
                TextField("Manufacturer", text: productBinding("manufacturer"))
                if premium.hasPremium {
                    Menu("Choose manufacturer") {
                        ForEach(ProCatalog.fireProducts.keys.sorted(), id: \.self) { name in
                            Button(name) {
                                guard premium.hasPremium, ProCatalog.fireProducts.keys.contains(name) else { return }
                                ProFireEvidence.updateProduct(&entry, key: "manufacturer", value: name)
                            }
                        }
                    }.disabled(!premium.hasPremium)
                }
                TextField("Product / system", text: productBinding("product"))
                if premium.hasPremium {
                    Menu("Choose product") {
                        ForEach(ProCatalog.fireProducts[entry.values["manufacturer"] ?? ""] ?? [], id: \.self) { name in
                            Button(name) {
                                guard premium.hasPremium,
                                      (ProCatalog.fireProducts[entry.values["manufacturer"] ?? ""] ?? []).contains(name) else { return }
                                ProFireEvidence.updateProduct(&entry, key: "product", value: name)
                            }
                        }
                    }.disabled(!premium.hasPremium || (ProCatalog.fireProducts[entry.values["manufacturer"] ?? ""] ?? []).isEmpty)
                }
                if !premium.hasPremium { Label("Premium", systemImage: "crown") }
                Text("Changing a product clears its previous evidence references.").font(.footnote)
            }
            Section("Documented evidence") {
                ProFieldList(keys: ProSchema.fireEntry.filter { !["manufacturer", "product", "result"].contains($0) }, kind: .firestop, values: $entry.values)
            }
            Section("Evidence photos") {
                ProEvidenceEditor(files: $entry.evidenceFiles, kinds: [.before, .after])
            }
            Section("Preliminary evidence checks") {
                let issues = ProFireEvidence.issues(entry, site: site, inspector: inspector)
                ForEach(issues, id: \.self) { issue in
                    Text(ProTechnicalLanguage.label(issue, kind: .firestop, language: language)).foregroundStyle(.secondary)
                }
                if issues.isEmpty { Text("No missing fields in the preliminary check. This is not approval.") }
            }
            Section("Inspection status") {
                Text("Observation record only. Automatic technical acceptance is not available.")
                    .font(.footnote)
                Text(ProTechnicalLanguage.label("pending", kind: .firestop, language: language))
            }
        }
        .navigationTitle(ProL10n.text("Firestop") + " " + String(entry.number))
    }
    private func productBinding(_ key: String) -> Binding<String> {
        Binding(get: { entry.values[key] ?? "" }, set: { ProFireEvidence.updateProduct(&entry, key: key, value: $0) })
    }
}

struct ProPointEditor: View {
    @Binding var point: ProMeasurementPoint
    var body: some View {
        Form {
            Section("Point details") {
                ProFieldList(keys: ProSchema.moisturePoint, kind: .moisture, values: $point.values)
            }
            Section("Point photos") {
                ProEvidenceEditor(files: $point.evidenceFiles, kinds: [.photo])
            }
            Section("Readings") {
                ForEach($point.readings) { $reading in
                    let id = reading.id
                    let title = ProL10n.text("Reading") + " " + String(reading.number)
                    NavigationLink(title) { ProReadingEditor(reading: $reading) }
                        .modifier(ProConfirmedRemoval(title: title) { point.removeReading(id) })
                }
                Button("Add repeat measurement") { point.addReading() }
            }
        }
        .navigationTitle(ProL10n.text("Point") + " " + String(point.number))
    }
}

struct ProReadingEditor: View {
    @AppStorage("appLanguage") private var language = "en"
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
                    ForEach(ProSchema.moistureMethods, id: \.self) { Text(ProTechnicalLanguage.label($0, kind: .moisture, language: language)).tag($0) }
                }.disabled(hasEvidence)
                Picker("Unit", selection: Binding(get: { unit }, set: { reading.values["unit"] = $0 })) {
                    ForEach(ProMoistureDevices.units(method: method, instrument: reading.values["instrument"] ?? ""), id: \.self) { Text(ProTechnicalLanguage.label($0, kind: .moisture, language: language)).tag($0) }
                }.disabled(hasMeasuredEvidence)
                if hasEvidence { Text("Add a new reading to change the method or unit.").font(.footnote) }
                if !hasEvidence {
                    Menu("Choose instrument") {
                        ForEach(ProMoistureDevices.all.filter { $0.methods.contains(method) }, id: \.name) { device in
                            Button(device.name) {
                                reading.values["instrument"] = device.name
                                reading.values["unit"] = ProMoistureDevices.units(method: method, instrument: device.name).first ?? unit
                            }
                        }
                    }
                }
            }
            Section("Measurement evidence") {
                ProFieldList(keys: ProSchema.moistureReading.filter {
                    !["method", "unit", "reviewed"].contains($0) &&
                    !(ProMoistureMath.isCalculated(method) && $0 == "value") &&
                    ProMoistureMath.visible($0, method: method, unit: unit)
                }, kind: .moisture, values: $reading.values)
                if ProMoistureMath.isCalculated(method) {
                    LabeledContent(ProTechnicalLanguage.label("value", kind: .moisture, language: language)) {
                        Text(ProMoistureMath.calculated(reading.values) ?? "—")
                    }
                    Text("Calculated from the documented inputs. This is not a validated measurement or approval.").font(.footnote)
                }
                if method == "rbkScreed", let correction = ProMoistureMath.screedCorrection(temperature: reading.values["sampleTemp"] ?? "") {
                    Button("Use calculated temperature correction") {
                        reading.values["rbkTempCorrection"] = NSDecimalNumber(decimal: correction).stringValue
                    }
                }
                if ["rbkConcrete", "rbkScreed"].contains(method), let correction = ProMoistureMath.knownCapacity(instrument: reading.values["instrument"] ?? "") {
                    Button("Use catalog sensor correction") {
                        reading.values["rbkCapacityCorrection"] = NSDecimalNumber(decimal: correction).stringValue
                    }
                }
            }
            Section("Evidence checks") {
                let issues = ProMoistureEvidence.issues(reading.values)
                if issues.isEmpty { Text("No missing fields in the current evidence check. Not an approval.") }
                ForEach(issues, id: \.self) { key in
                    Label(ProTechnicalLanguage.label(key, kind: .moisture, language: language), systemImage: "exclamationmark.circle").foregroundStyle(.secondary)
                }
                Text("Dates: yyyy-MM-ddTHH:mm. Confirmation fields: yes or no.").font(.caption)
            }
            Section("Reading photos") {
                ProEvidenceEditor(files: $reading.evidenceFiles, kinds: [.photo])
            }
            Section {
                Text(ProTechnicalLanguage.label("warning", kind: .moisture, language: language)).font(.footnote)
                Text("No automatic limit comparison or suitability decision is enabled.").font(.footnote)
            }
        }
        .navigationTitle(ProL10n.text("Reading") + " " + String(reading.number))
    }
    private var hasMeasuredEvidence: Bool {
        !(reading.evidenceFiles ?? []).isEmpty || reading.values.contains { key, value in !["method", "unit", "instrument"].contains(key) && !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }
    private var hasEvidence: Bool {
        !(reading.evidenceFiles ?? []).isEmpty || reading.values.contains { key, value in !["method","unit"].contains(key) && !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }
}

struct ProConsumptionView: View {
    let fields: [String: String]
    let surface: String
    let title: String
    var body: some View {
        let area = fields[surface + "AreaM2"] ?? ""
        let total = fields[surface + "WaterproofingConsumptionLitres"] ?? ""
        let rate = fields[surface + "RequiredWaterproofingConsumptionPerM2"] ?? ""
        VStack(alignment: .leading) {
            Text(title).font(.headline)
            LabeledContent("Actual per m²", value: ProWaterproofingMath.display(ProWaterproofingMath.actualPerArea(area: area, total: total)))
            LabeledContent("Required total", value: ProWaterproofingMath.display(ProWaterproofingMath.requiredTotal(area: area, rate: rate)))
        }
    }
}


// A row is removed only after a second, explicit action. Bind to its stable
// identifier, not the current index, and recheck offline access at confirmation.
struct ProConfirmedRemoval: ViewModifier {
    let title: String
    let remove: () -> Void
    @AppStorage("appLanguage") private var language = "en"
    @EnvironmentObject private var premium: ProPremium
    @EnvironmentObject private var network: ProNetwork
    @State private var confirming = false
    init(title: String, remove: @escaping () -> Void) {
        self.title = title
        self.remove = remove
    }
    private var deleteLabel: String {
        let codes = ["fi","en","sv","nb","da","et","lv","lt","ru","de","fr","es","it","pl","nl","pt","cs","sk","hu","ro","bg","hr","sl","el","uk"]
        let labels = ["Poista","Delete","Ta bort","Slett","Slet","Kustuta","Dzēst","Pašalinti","Удалить","Löschen","Supprimer","Eliminar","Elimina","Usuń","Verwijderen","Eliminar","Odstranit","Odstrániť","Törlés","Șterge","Изтрий","Izbriši","Izbriši","Διαγραφή","Видалити"]
        return labels[codes.firstIndex(of: language) ?? 1]
    }
    private var allowed: Bool { premium.hasPremium || network.status == .online }
    func body(content: Content) -> some View {
        content
            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                Button(role: .destructive) { confirming = true } label: {
                    Label(deleteLabel, systemImage: "trash")
                }.disabled(!allowed)
            }
            .confirmationDialog(deleteLabel + "?", isPresented: $confirming, titleVisibility: .visible) {
                Button(deleteLabel, role: .destructive) { if allowed { remove() } }
                Button("Cancel", role: .cancel) {}
            } message: { Text(title) }
    }
}
