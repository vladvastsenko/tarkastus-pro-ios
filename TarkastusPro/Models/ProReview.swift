import Foundation

// A local reviewer confirmation, not a certificate, digital signature,
// independent authentication or a technical compliance verdict.
struct ProReview: Codable, Equatable {
    let inspector: String
    let date: Date
    let fingerprint: String
}

enum ProReviewPolicy {
    static func fingerprint(_ draft: ProDraft, root: URL = ProAttachmentStore.directory) throws -> String {
        var copy = draft
        copy.review = nil
        copy.modifiedAt = copy.createdAt
        let encoded = try JSONEncoder().encode(copy)
        guard var object = try JSONSerialization.jsonObject(with: encoded) as? [String: Any] else { throw CocoaError(.fileReadCorruptFile) }
        // Codable Set ordering is not stable. Canonicalize it before hashing.
        if var options = object["pdfOptions"] as? [String: Any], let keys = options["visibleFields"] as? [String] {
            options["visibleFields"] = keys.sorted()
            object["pdfOptions"] = options
        }
        var archive = ProArchive()
        archive.upsert(copy)
        let items = try ProPrivateBackup.references(archive: archive, preferences: ProPreferences())
        object["attachmentChecksums"] = try items.map { item in
            ["id": item.id.uuidString, "hash": ProDigest.hash(try ProAttachmentStore.read(item, directory: root))]
        }
        return ProDigest.hash(try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]))
    }

    static func confirm(_ draft: ProDraft, root: URL = ProAttachmentStore.directory) throws -> ProReview {
        let name = draft.inspector.trimmingCharacters(in: .whitespacesAndNewlines)
        guard draft.kind != .finalReport, !name.isEmpty,
              !draft.site.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw CocoaError(.fileWriteUnknown)
        }
        return ProReview(inspector: name, date: Date(), fingerprint: try fingerprint(draft, root: root))
    }

    static func current(_ draft: ProDraft, root: URL = ProAttachmentStore.directory) -> Bool {
        guard let review = draft.review, review.inspector == draft.inspector.trimmingCharacters(in: .whitespacesAndNewlines),
              let digest = try? fingerprint(draft, root: root) else { return false }
        return digest == review.fingerprint
    }
}
