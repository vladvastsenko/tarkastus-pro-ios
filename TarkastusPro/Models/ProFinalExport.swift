import Foundation

// Only free-form documents can currently be finalized. Technical protocols
// and collections containing them remain explicitly marked drafts.
enum ProFinalExport {
    static func eligible(_ draft: ProDraft) -> Bool {
        func filled(_ s: String?) -> Bool {
            !(s ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        return draft.kind == .freeform && filled(draft.projectFields["Title"]) &&
            filled(draft.projectFields["Content"]) && filled(draft.site) &&
            draft.fireEntries.isEmpty && draft.moisturePoints.isEmpty &&
            draft.sourceReportIDs.isEmpty && (draft.materials ?? []).isEmpty
    }
    static func name(_ draft: ProDraft) -> String {
        [draft.projectFields["Title"] ?? "", draft.site]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }.joined(separator: "_")
    }
    static func validate(_ draft: ProDraft) throws {
        guard eligible(draft) else {
            throw NSError(domain: "ProFinalExport", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "Only a free-form document with a title, site and content can be finalized."
            ])
        }
    }
}
