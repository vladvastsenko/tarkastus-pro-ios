import Foundation

// Finished observation records do not constitute automatic approval.
// A technical record requires a current, explicit reviewer confirmation.
enum ProFinalExport {
    private static func filled(_ s: String?) -> Bool {
        !(s ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    static func issues(_ draft: ProDraft, sources: [ProDraft] = [], root: URL = ProAttachmentStore.directory) -> [String] {
        var issues: [String] = []
        if !filled(draft.site) { issues.append("Site") }
        if draft.kind != .finalReport && !draft.sourceReportIDs.isEmpty { issues.append("Unexpected source reports") }
        switch draft.kind {
        case .freeform:
            if !filled(draft.projectFields["Title"]) { issues.append("Title") }
            if !filled(draft.projectFields["Content"]) { issues.append("Content") }
            if !draft.fireEntries.isEmpty || !draft.moisturePoints.isEmpty || !(draft.materials ?? []).isEmpty { issues.append("Unexpected technical records") }
        case .waterproofing:
            if !filled(draft.inspector) { issues.append("Inspector") }
            if !filled(draft.projectFields["inspectionDate"]) { issues.append("Inspection date") }
            if !filled(draft.projectFields["inspectionResult"]) { issues.append("Inspector's finding") }
            if !(draft.materials ?? []).contains(where: { filled($0.product) && filled($0.manufacturer) }) {
                issues.append("Document at least one material and manufacturer")
            }
            if !draft.fireEntries.isEmpty || !draft.moisturePoints.isEmpty { issues.append("Unexpected technical records") }
        case .firestop:
            if !filled(draft.inspector) { issues.append("Inspector") }
            if draft.fireEntries.isEmpty { issues.append("Add a firestop record") }
            if !draft.moisturePoints.isEmpty { issues.append("Unexpected moisture records") }
            for entry in draft.fireEntries {
                for key in ["location", "construction", "service"] where !filled(entry.values[key]) {
                    issues.append("F" + String(entry.number) + ": " + ProSchema.label(key, kind: .firestop))
                }
            }
        case .moisture:
            if !filled(draft.inspector) { issues.append("Inspector") }
            if draft.moisturePoints.isEmpty { issues.append("Add a measurement point") }
            if !draft.fireEntries.isEmpty { issues.append("Unexpected firestop records") }
            for point in draft.moisturePoints {
                if !filled(point.values["location"]) { issues.append("M" + String(point.number) + ": Location") }
                if point.readings.isEmpty { issues.append("M" + String(point.number) + ": No readings") }
                for reading in point.readings {
                    for key in ProMoistureEvidence.issues(reading.values) {
                        issues.append("M" + String(point.number) + "/" + String(reading.number) + ": " + ProSchema.label(key, kind: .moisture))
                    }
                }
            }
        case .finalReport:
            if !filled(draft.inspector) { issues.append("Inspector") }
            if !draft.fireEntries.isEmpty || !draft.moisturePoints.isEmpty || !(draft.materials ?? []).isEmpty { issues.append("Unexpected technical records") }
            do { _ = try ProCollection.resolve(draft, sources: sources, root: root) }
            catch { issues.append(error.localizedDescription) }
        }
        let hasSignature = (draft.evidenceFiles ?? []).contains { $0.kind == .signature }
        if (draft.kind != .freeform || hasSignature) && !ProReviewPolicy.current(draft, root: root) {
            issues.append("Confirm review of the current version")
        }
        if (draft.evidenceFiles ?? []).filter({ $0.kind == .signature }).count > 1 {
            issues.append("Only one report signature is allowed")
        }
        return issues
    }
    static func eligible(_ draft: ProDraft, sources: [ProDraft] = [], root: URL = ProAttachmentStore.directory) -> Bool {
        issues(draft, sources: sources, root: root).isEmpty
    }
    static func name(_ draft: ProDraft) -> String {
        let title: String
        switch draft.kind {
        case .freeform: title = draft.projectFields["Title"] ?? ProL10n.title(draft.kind, language:draft.pdfLanguage)
        case .firestop, .moisture: title = ProTechnicalLanguage.label("title",kind:draft.kind,language:draft.pdfLanguage)
        default: title = ProL10n.title(draft.kind,language:draft.pdfLanguage)
        }
        // The current iOS format has one editable site field and no separate
        // object clarification. Do not invent a project ID/address or take it
        // from the customer name: use the user-entered site verbatim after sanitizing.
        let control = filenamePart(title)
        let object = filenamePart(draft.site)
        return [control.isEmpty ? "Report" : control, object]
            .filter { !$0.isEmpty }.joined(separator: "_")
    }
    private static func filenamePart(_ value: String) -> String {
        let safe = value.replacingOccurrences(of: #"[/\\:*?"<>|\p{Cntrl}]+"#, with: "_", options: .regularExpression)
        let edges = CharacterSet(charactersIn: "_. ")
        let trimmed = safe.split(whereSeparator: \.isWhitespace).joined(separator: " ").trimmingCharacters(in: edges)
        var clipped = ""
        var byteCount = 0
        for character in trimmed {
            let width = String(character).utf8.count
            if byteCount + width > 114 { break }
            clipped.append(character)
            byteCount += width
        }
        return clipped.trimmingCharacters(in: edges)
    }
    static func validate(_ draft: ProDraft, sources: [ProDraft] = []) throws {
        let missing = issues(draft, sources: sources)
        guard missing.isEmpty else {
            throw NSError(domain: "ProFinalExport", code: 1, userInfo: [NSLocalizedDescriptionKey: missing.joined(separator: "\n")])
        }
    }
}
