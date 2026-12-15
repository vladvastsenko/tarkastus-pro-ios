import Foundation

// Versioned, app-local archive. Loading failure must never be treated as an empty archive.
struct ProArchive: Codable {
    static let currentVersion = 1
    var version = currentVersion
    var drafts: [ProDraft] = []

    static func read(from file: URL) throws -> ProArchive {
        guard FileManager.default.fileExists(atPath: file.path) else { return ProArchive() }
        let archive = try JSONDecoder().decode(Self.self, from: Data(contentsOf: file))
        guard archive.version == currentVersion else { throw CocoaError(.fileReadCorruptFile) }
        return archive
    }

    func write(to file: URL) throws {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(self).write(to: file, options: .atomic)
    }

    mutating func upsert(_ draft: ProDraft) {
        drafts.removeAll { $0.id == draft.id }
        drafts.insert(draft, at: 0)
    }
}
