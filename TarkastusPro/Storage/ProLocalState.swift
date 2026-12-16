import Foundation

// One atomic commit point for drafts and preferences. Legacy files are kept intact.
struct ProLocalState: Codable {
    let version: Int
    var archive: ProArchive
    var preferences: ProPreferences
    static var root: URL { ProAttachmentStore.directory.deletingLastPathComponent() }
    static func load(root: URL = ProLocalState.root) throws -> Self {
        let file = root.appendingPathComponent("state-v1.json")
        if FileManager.default.fileExists(atPath: file.path) {
            let state = try JSONDecoder().decode(Self.self, from: Data(contentsOf: file))
            guard state.version == 1, state.archive.version == ProArchive.currentVersion else { throw CocoaError(.fileReadCorruptFile) }
            return state
        }
        let archive = try ProArchive.read(from: root.appendingPathComponent("drafts.json"))
        let old = root.appendingPathComponent("preferences.json")
        let preferences = FileManager.default.fileExists(atPath: old.path) ? try JSONDecoder().decode(ProPreferences.self, from: Data(contentsOf: old)) : ProPreferences()
        return Self(version: 1, archive: archive, preferences: preferences)
    }
    func save(root: URL = ProLocalState.root) throws {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try JSONEncoder().encode(self).write(to: root.appendingPathComponent("state-v1.json"), options: .atomic)
    }

    // Full restore still requires an empty archive. Group imports merge by UUID.
    // Existing attachments are immutable;
    // identical files are reused, conflicting files fail before the state commit.
    static func restore(_ bytes: Data, current: Self, root: URL = ProLocalState.root) throws -> Self {
        let backup = try ProPrivateBackup.read(bytes)
        guard backup.group != nil || current.archive.drafts.isEmpty else {
            throw NSError(domain: "ProRestore", code: 1, userInfo: [NSLocalizedDescriptionKey: "Restore requires an empty report archive. Existing reports have not been changed."])
        }
        // Refuse to restore over an archive changed since the caller took its snapshot.
        let disk = try load(root: root)
        guard disk.archive.version == current.archive.version,
              disk.archive.drafts == current.archive.drafts,
              disk.preferences == current.preferences else { throw CocoaError(.fileWriteFileExists) }
        var merged = current.archive
        if backup.group != nil {
            var existing: [UUID: ProDraft] = [:]
            for draft in current.archive.drafts {
                guard existing.updateValue(draft, forKey: draft.id) == nil else { throw CocoaError(.fileReadCorruptFile) }
            }
            for draft in backup.archive.drafts {
                if let original = existing[draft.id] {
                    guard original == draft else {
                        throw NSError(domain: "ProRestore", code: 2, userInfo: [NSLocalizedDescriptionKey: "A report with the same ID has different contents. Nothing was imported."])
                    }
                } else { merged.drafts.append(draft) }
            }
        }
        let evidence = root.appendingPathComponent("evidence", isDirectory: true)
        let fm = FileManager.default
        try fm.createDirectory(at: evidence, withIntermediateDirectories: true)
        let info = try evidence.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
        guard info.isDirectory == true, info.isSymbolicLink != true else { throw CocoaError(.fileWriteFileExists) }
        for blob in backup.attachments {
            let target = evidence.appendingPathComponent(blob.item.fileName)
            if fm.fileExists(atPath: target.path) {
                guard try ProAttachmentStore.read(blob.item, directory: evidence) == blob.data else { throw CocoaError(.fileWriteFileExists) }
            } else if (try? target.resourceValues(forKeys: [.isSymbolicLinkKey]).isSymbolicLink) == true {
                throw CocoaError(.fileWriteFileExists)
            }
        }
        if backup.group == nil {
            // Preserve settings before a full restore. A group never changes existing
            // reports or settings, avoiding a full-size recovery copy on additive import.
            let recovery = try ProPrivateBackup.create(archive: current.archive, preferences: current.preferences, root: evidence)
            let recoveryDir = root.appendingPathComponent("Recovery", isDirectory: true)
            try fm.createDirectory(at: recoveryDir, withIntermediateDirectories: true)
            try recovery.write(to: recoveryDir.appendingPathComponent(UUID().uuidString + ".json"), options: .withoutOverwriting)
        }
        var added: [URL] = []
        do {
            for blob in backup.attachments {
                let target = evidence.appendingPathComponent(blob.item.fileName)
                if fm.fileExists(atPath: target.path) {
                    // A concurrent import may have created this attachment since preflight.
                    guard try ProAttachmentStore.read(blob.item, directory: evidence) == blob.data else {
                        throw CocoaError(.fileWriteFileExists)
                    }
                    continue
                }
                try blob.data.write(to: target, options: .withoutOverwriting)
                added.append(target)
                guard try ProAttachmentStore.read(blob.item, directory: evidence) == blob.data else { throw CocoaError(.fileReadCorruptFile) }
            }
            let latest = try load(root: root)
            guard latest.archive.version == current.archive.version,
                  latest.archive.drafts == current.archive.drafts,
                  latest.preferences == current.preferences else { throw CocoaError(.fileWriteFileExists) }
            let next = backup.group == nil
                ? Self(version: 1, archive: backup.archive, preferences: backup.preferences)
                : Self(version: 1, archive: merged, preferences: current.preferences)
            try next.save(root: root)
            return next
        } catch {
            for file in added { try? fm.removeItem(at: file) }
            throw error
        }
    }
}
