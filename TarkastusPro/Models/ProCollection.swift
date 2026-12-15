import Foundation

// A collection is a manifest of exact, reviewed source versions. A changed
// or missing source invalidates the manifest; older exported PDFs remain intact.
struct ProCollectionSource: Codable, Equatable, Identifiable {
    let id: UUID
    let fingerprint: String
    let review: ProReview
}

enum ProCollection {
    static func select(_ draft: ProDraft, sources: [ProDraft], root: URL = ProAttachmentStore.directory) throws -> [ProCollectionSource] {
        guard draft.kind == .finalReport, !draft.sourceReportIDs.isEmpty,
              Set(draft.sourceReportIDs).count == draft.sourceReportIDs.count,
              draft.sourceReportIDs.count <= 100 else { throw CocoaError(.fileReadCorruptFile) }
        return try draft.sourceReportIDs.map { id in
            guard let source = sources.first(where: { $0.id == id }), source.kind != .finalReport,
                  source.id != draft.id,
                  !draft.site.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  source.site.trimmingCharacters(in: .whitespacesAndNewlines) == draft.site.trimmingCharacters(in: .whitespacesAndNewlines),
                  let review = source.review, ProReviewPolicy.current(source, root: root),
                  ProFinalExport.eligible(source, root: root) else {
                throw NSError(domain: "ProCollection", code: 1, userInfo: [NSLocalizedDescriptionKey: "Each source must belong to this site and have a current review and complete export data."])
            }
            return ProCollectionSource(id: id, fingerprint: try ProReviewPolicy.fingerprint(source, root: root), review: review)
        }
    }

    static func resolve(_ draft: ProDraft, sources: [ProDraft], root: URL = ProAttachmentStore.directory) throws -> [ProDraft] {
        let expected = try select(draft, sources: sources, root: root)
        guard draft.collectionSources == expected else {
            throw NSError(domain: "ProCollection", code: 2, userInfo: [NSLocalizedDescriptionKey: "Source versions changed. Confirm the current source versions again."])
        }
        return try expected.map { item in
            guard let source = sources.first(where: { $0.id == item.id }) else { throw CocoaError(.fileReadNoSuchFile) }
            return source
        }
    }
}
