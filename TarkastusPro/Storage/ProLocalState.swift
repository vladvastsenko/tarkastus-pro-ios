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

    // Restore only into an empty report archive. Existing attachments are immutable;
    // identical files are reused, conflicting files fail before the state commit.
    static func restore(_ bytes: Data, current: Self, root: URL = ProLocalState.root) throws -> Self {
        guard current.archive.drafts.isEmpty else {
            throw NSError(domain: "ProRestore", code: 1, userInfo: [NSLocalizedDescriptionKey: "Restore requires an empty report archive. Existing reports have not been changed."])
        }
        let backup = try ProPrivateBackup.read(bytes)
        let evidence = root.appendingPathComponent("evidence", isDirectory: true)
        let fm = FileManager.default
        try fm.createDirectory(at: evidence, withIntermediateDirectories: true)
        for blob in backup.attachments {
            let target = evidence.appendingPathComponent(blob.item.fileName)
            if fm.fileExists(atPath: target.path) {
                guard try ProAttachmentStore.read(blob.item, directory: evidence) == blob.data else { throw CocoaError(.fileWriteFileExists) }
            } else if (try? target.resourceValues(forKeys: [.isSymbolicLinkKey]).isSymbolicLink) == true {
                throw CocoaError(.fileWriteFileExists)
            }
        }
        // Preserve the previous state including profile assets, even on a fresh report archive.
        let recovery = try ProPrivateBackup.create(archive: current.archive, preferences: current.preferences, root: evidence)
        let recoveryDir = root.appendingPathComponent("Recovery", isDirectory: true)
        try fm.createDirectory(at: recoveryDir, withIntermediateDirectories: true)
        try recovery.write(to: recoveryDir.appendingPathComponent(UUID().uuidString + ".json"), options: .withoutOverwriting)
        var added: [URL] = []
        do {
            for blob in backup.attachments {
                let target = evidence.appendingPathComponent(blob.item.fileName)
                if fm.fileExists(atPath: target.path) { continue }
                try blob.data.write(to: target, options: .withoutOverwriting)
                added.append(target)
                guard try ProAttachmentStore.read(blob.item, directory: evidence) == blob.data else { throw CocoaError(.fileReadCorruptFile) }
            }
            let next = Self(version: 1, archive: backup.archive, preferences: backup.preferences)
            try next.save(root: root)
            return next
        } catch {
            for file in added { try? fm.removeItem(at: file) }
            throw error
        }
    }
}
