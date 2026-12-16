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

    func canRemove(_ id: UUID) -> Bool {
        !drafts.contains { $0.id != id && ($0.sourceReportIDs.contains(id) || ($0.collectionSources ?? []).contains { $0.id == id }) }
    }

    // Keep already exported PDFs and immutable attachment bytes intact.
    mutating func remove(_ id: UUID) throws {
        guard canRemove(id) else { throw CocoaError(.fileWriteFileExists) }
        drafts.removeAll { $0.id == id }
    }

    mutating func upsert(_ draft: ProDraft) {
        drafts.removeAll { $0.id == draft.id }
        drafts.insert(draft, at: 0)
    }
}

enum ProReportSearch {
    static func normalize(_ value: String) -> String {
        value.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
    }
    static func matches(_ query: String, draft: ProDraft, title: String) -> Bool {
        let terms = normalize(query).split(separator: " ")
        guard !terms.isEmpty else { return true }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        var fields = [draft.customer, draft.site, draft.inspector, title, draft.projectFields["Title"] ?? ""]
        for date in [draft.createdAt, draft.modifiedAt] {
            for format in ["yyyy-MM-dd", "d.M.yyyy", "dd.MM.yyyy", "dd/MM/yyyy"] {
                formatter.dateFormat = format
                fields.append(formatter.string(from: date))
            }
        }
        let haystack = normalize(fields.joined(separator: " "))
        return terms.allSatisfy { haystack.contains($0) }
    }
    static func title(_ language: String) -> String {
        let codes = ["en","fi","sv","nb","da","et","lv","lt","ru","de","fr","es","it","pl","nl","pt","cs","sk","hu","ro","bg","hr","sl","el","uk"]
        let labels = ["Search","Haku","Sök","Søk","Søg","Otsi","Meklēt","Ieškoti","Поиск","Suchen","Rechercher","Buscar","Cerca","Szukaj","Zoeken","Pesquisar","Hledat","Hľadať","Keresés","Caută","Търсене","Pretraži","Iskanje","Αναζήτηση","Пошук"]
        return labels[codes.firstIndex(of: language) ?? 0]
    }
}
