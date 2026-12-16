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

enum ProReportGroupScope: Hashable {
    case all
    case client(String?)
    case object(client: String?, site: String?)

    var isScoped: Bool { self != .all }

    var marker: ProBackupGroup? {
        switch self {
        case .all: return nil
        case let .client(client): return ProBackupGroup(kind: .client, client: client, site: nil)
        case let .object(client, site): return ProBackupGroup(kind: .object, client: client, site: site)
        }
    }

    func includes(_ draft: ProDraft) -> Bool {
        let client = ProReportGroups.label(draft.customer), site = ProReportGroups.label(draft.site)
        switch self {
        case .all: return true
        case let .client(value): return client == value
        case let .object(value, object): return client == value && site == object
        }
    }
}

struct ProBackupGroup: Codable, Equatable {
    enum Kind: String, Codable { case client, object }
    let kind: Kind
    let client: String?
    let site: String?
    var scope: ProReportGroupScope {
        switch kind {
        case .client: return .client(client)
        case .object: return .object(client: client, site: site)
        }
    }
    var valid: Bool {
        (client == nil || ProReportGroups.label(client ?? "") == client) &&
        (site == nil || ProReportGroups.label(site ?? "") == site) &&
        (kind == .object || site == nil)
    }
}

enum ProReportGroups {
    struct Client: Identifiable {
        let name: String?
        let objects: [Site]
        var id: ProReportGroupScope { .client(name) }
    }
    struct Site: Identifiable {
        let client: String?
        let name: String?
        let drafts: [ProDraft]
        var id: ProReportGroupScope { .object(client: client, site: name) }
    }

    // Existing Pro iOS archives have only customer/site text and report UUIDs.
    // Trim surrounding whitespace, but never fold case, accents, or internal spaces.
    static func label(_ value: String) -> String? {
        let cleaned = value.trimmingCharacters(in: .whitespacesAndNewlines).precomposedStringWithCanonicalMapping
        return cleaned.isEmpty ? nil : cleaned
    }

    private static func before(_ a: String?, _ b: String?) -> Bool {
        switch (a, b) {
        case (nil, .some): return false
        case (.some, nil): return true
        case let (.some(x), .some(y)):
            let order = x.localizedStandardCompare(y)
            return order == .orderedSame ? x < y : order == .orderedAscending
        default: return false
        }
    }

    static func folders(_ drafts: [ProDraft]) -> [Client] {
        let groups = Dictionary(grouping: drafts, by: { label($0.customer) })
        return groups.keys.sorted(by: before).map { client in
            let sites = Dictionary(grouping: groups[client, default: []], by: { label($0.site) })
            return Client(name: client, objects: sites.keys.sorted(by: before).map {
                Site(client: client, name: $0, drafts: sites[$0, default: []])
            })
        }
    }

    static func dependencies(_ draft: ProDraft) -> Set<UUID> {
        Set(draft.sourceReportIDs).union((draft.collectionSources ?? []).map(\.id))
    }

    static func snapshot(_ archive: ProArchive, scope: ProReportGroupScope) throws -> ProArchive {
        guard scope.isScoped else { return archive }
        var index: [UUID: ProDraft] = [:]
        for draft in archive.drafts {
            guard index.updateValue(draft, forKey: draft.id) == nil else { throw CocoaError(.fileReadCorruptFile) }
        }
        let roots = archive.drafts.filter(scope.includes)
        guard !roots.isEmpty else { throw CocoaError(.fileReadNoSuchFile) }
        var required = Set(roots.map(\.id)), todo = roots.flatMap { dependencies($0) }
        while let id = todo.popLast() {
            if required.contains(id) { continue }
            guard let source = index[id] else { throw CocoaError(.fileReadNoSuchFile) }
            // Legacy collections may contain sources elsewhere. Never silently
            // include another client or site in a file labelled for this scope.
            guard scope.includes(source) else { throw crossGroupError() }
            required.insert(id)
            todo.append(contentsOf: dependencies(source))
        }
        // Keep source versions and original order intact.
        return ProArchive(drafts: archive.drafts.filter { required.contains($0.id) })
    }

    private static func crossGroupError() -> NSError {
        let messages: [String: String] = [
            "en": "This combined report references another group. Choose All to include its sources safely.",
            "fi": "Koontiraportti viittaa toiseen ryhmään. Valitse Kaikki, jotta lähteet sisältyvät kopioon.",
            "ru": "Итоговый отчёт ссылается на другую группу. Выберите «Все», чтобы сохранить и исходные отчёты.",
            "et": "Koondaruanne viitab teisele rühmale. Lähtearuannete lisamiseks vali Kõik.",
            "sv": "Sammanställningen hänvisar till en annan grupp. Välj Alla för att ta med källorna.",
            "nb": "Samlerapporten viser til en annen gruppe. Velg Alle for å inkludere kildene.",
            "da": "Samlerapporten henviser til en anden gruppe. Vælg Alle for at medtage kilderne.",
            "it": "Il rapporto finale fa riferimento a un altro gruppo. Scegli Tutti per includere le fonti.",
            "fr": "Le rapport final référence un autre groupe. Choisissez Tous pour inclure les rapports sources.",
            "es": "El informe final hace referencia a otro grupo. Elige Todos para incluir los informes de origen.",
            "de": "Der Sammelbericht verweist auf eine andere Gruppe. Wähle Alle, um die Quellen einzuschließen.",
            "pl": "Raport zbiorczy odwołuje się do innej grupy. Wybierz Wszystkie, aby uwzględnić źródła.",
            "lt": "Suvestinė nurodo kitą grupę. Pasirinkite Visi, kad įtrauktumėte šaltinius.",
            "lv": "Apvienotais ziņojums atsaucas uz citu grupu. Lai iekļautu avotus, izvēlieties Visi.",
            "nl": "Het samengevoegde rapport verwijst naar een andere groep. Kies Alle om de bronnen op te nemen.",
            "pt": "O relatório final refere-se a outro grupo. Escolha Todos para incluir os relatórios de origem.",
            "cs": "Závěrečný protokol odkazuje na jinou skupinu. Pro zahrnutí zdrojů vyberte Vše.",
            "sk": "Záverečný protokol odkazuje na inú skupinu. Ak chcete zahrnúť zdroje, vyberte Všetky.",
            "hu": "Az összesített jelentés másik csoportra hivatkozik. A források felvételéhez válaszd az Összes lehetőséget.",
            "ro": "Raportul final face trimitere la alt grup. Alege Toate pentru a include sursele.",
            "bg": "Обобщеният отчет сочи към друга група. Изберете Всички, за да включите източниците.",
            "hr": "Završno izvješće upućuje na drugu grupu. Odaberite Sve za uključivanje izvora.",
            "sl": "Zbirno poročilo se sklicuje na drugo skupino. Za vključitev virov izberite Vse.",
            "el": "Η συγκεντρωτική αναφορά παραπέμπει σε άλλη ομάδα. Επιλέξτε Όλες για να συμπεριλάβετε τις πηγές.",
            "uk": "Підсумковий звіт посилається на іншу групу. Виберіть «Усі», щоб включити вихідні звіти."
        ]
        return NSError(domain: "ProReportGroups", code: 1, userInfo: [NSLocalizedDescriptionKey: messages[ProL10n.current] ?? messages["en"]!])
    }

    static func newSourceMatches(_ source: ProDraft, target: ProDraft) -> Bool {
        // Keep the existing final-report nonempty-site requirement. New picks must
        // also match client; pre-existing manifests keep their old review semantics.
        label(target.site) != nil && label(source.site) == label(target.site) && label(source.customer) == label(target.customer)
    }
}
