import Foundation

// Portable iOS-only backup: archive, settings and all referenced attachments.
// No Android JSON compatibility is claimed. Shared PDFs are synchronized separately.
struct ProPrivateBackup: Codable {
    static let maxBytes = 64 * 1024 * 1024
    let version: Int
    let archive: ProArchive
    let preferences: ProPreferences
    let attachments: [Blob]
    let group: ProBackupGroup?
    struct Blob: Codable {
        let item: ProAttachment
        let data: Data
        let sha256: String
    }
    static func references(archive: ProArchive, preferences: ProPreferences) throws -> [ProAttachment] {
        var items: [ProAttachment] = []
        func profile(_ p: ProProfile?) {
            if let logo = p?.logo { items.append(logo) }
            if let signature = p?.signature { items.append(signature) }
        }
        profile(preferences.profile)
        for draft in archive.drafts {
            profile(draft.profileSnapshot)
            items += draft.evidenceFiles ?? []
            for entry in draft.fireEntries { items += entry.evidenceFiles ?? [] }
            for point in draft.moisturePoints {
                items += point.evidenceFiles ?? []
                for reading in point.readings { items += reading.evidenceFiles ?? [] }
            }
        }
        var unique: [UUID: ProAttachment] = [:]
        for item in items {
            if let old = unique[item.id], old.kind != item.kind || old.byteCount != item.byteCount { throw CocoaError(.fileReadCorruptFile) }
            unique[item.id] = item
        }
        return unique.values.sorted { $0.id.uuidString < $1.id.uuidString }
    }
    static func create(archive: ProArchive, preferences: ProPreferences, root: URL = ProAttachmentStore.directory, scope: ProReportGroupScope = .all) throws -> Data {
        let snapshot = try ProReportGroups.snapshot(archive, scope: scope)
        // A group import never transfers or replaces global settings. Report profiles,
        // marks, evidence, and reviewed source versions remain part of the drafts.
        let savedPreferences = scope.isScoped ? ProPreferences() : preferences
        var total = 0
        let items = try references(archive: snapshot, preferences: savedPreferences)
        let blobs = try items.map { item -> Blob in
            guard item.byteCount > 0, item.byteCount <= ProAttachmentStore.maxBytes, total <= maxBytes - item.byteCount else { throw CocoaError(.fileWriteOutOfSpace) }
            total += item.byteCount
            let data = try ProAttachmentStore.read(item, directory: root)
            return Blob(item: item, data: data, sha256: ProDigest.hash(data))
        }
        let data = try JSONEncoder().encode(Self(version: scope.isScoped ? 2 : 1, archive: snapshot, preferences: savedPreferences, attachments: blobs, group: scope.marker))
        guard data.count <= maxBytes else { throw CocoaError(.fileWriteOutOfSpace) }
        _ = try read(data)
        return data
    }
    static func read(_ data: Data) throws -> Self {
        guard data.count <= maxBytes else { throw CocoaError(.fileReadTooLarge) }
        let backup = try JSONDecoder().decode(Self.self, from: data)
        guard (backup.version == 1 && backup.group == nil) || (backup.version == 2 && backup.group?.valid == true),
              backup.archive.version == ProArchive.currentVersion,
              Set(backup.archive.drafts.map(\.id)).count == backup.archive.drafts.count else { throw CocoaError(.fileReadCorruptFile) }
        if let group = backup.group {
            let closed = try ProReportGroups.snapshot(backup.archive, scope: group.scope)
            guard closed.drafts == backup.archive.drafts, backup.preferences == ProPreferences() else { throw CocoaError(.fileReadCorruptFile) }
        }
        let refs = try references(archive: backup.archive, preferences: backup.preferences)
        guard Set(backup.attachments.map { $0.item.id }).count == backup.attachments.count,
              refs.count == backup.attachments.count else { throw CocoaError(.fileReadCorruptFile) }
        for blob in backup.attachments {
            guard let ref = refs.first(where: { $0.id == blob.item.id }),
                  ref.kind == blob.item.kind, ref.byteCount == blob.data.count,
                  blob.item.byteCount == blob.data.count, blob.data.count > 0,
                  blob.data.count <= ProAttachmentStore.maxBytes,
                  ProDigest.hash(blob.data) == blob.sha256 else { throw CocoaError(.fileReadCorruptFile) }
        }
        return backup
    }
}
