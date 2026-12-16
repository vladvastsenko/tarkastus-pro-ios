import Foundation

struct ProProfile: Codable, Equatable {
    var firstName = ""
    var lastName = ""
    var company = ""
    var businessID = ""
    var role = ""
    var phone = ""
    var email = ""
    var address = ""
    var certificate = ""
    var header = ""
    var footer = ""
    var logo: ProAttachment? = nil
    var signature: ProAttachment? = nil
    var displayName: String { [firstName, lastName].filter { !$0.isEmpty }.joined(separator: " ") }

    static let fields = ["firstName", "lastName", "company", "businessID", "role", "phone", "email", "address", "certificate"]
    func value(_ key: String) -> String {
        switch key {
        case "firstName": return firstName
        case "lastName": return lastName
        case "company": return company
        case "businessID": return businessID
        case "role": return role
        case "phone": return phone
        case "email": return email
        case "address": return address
        case "certificate": return certificate
        default: return ""
        }
    }
    static func label(_ key: String) -> String {
        ["firstName": "First name", "lastName": "Last name", "company": "Company", "businessID": "Business ID",
         "role": "Job title", "phone": "Phone", "email": "Email", "address": "Address", "certificate": "Certificate"][key] ?? key
    }
}

enum ProPDFPages: String, Codable, CaseIterable {
    case all, first, last
    func visible(_ page: Int, _ total: Int) -> Bool {
        self == .all || (self == .first && page == 1) || (self == .last && page == total)
    }
}
struct ProPDFPlacement: Codable, Equatable {
    var right = false
    var bottom = false
    var pages: ProPDFPages = .first
}
struct ProPDFOptions: Codable, Equatable {
    // Missing placement preserves the original report-body/fixed-header layout.
    var placements: [String:ProPDFPlacement]? = nil
    static let placementFields = ProProfile.fields + ["header","footer","logo","signature"]
    static func defaultPlacement(_ field: String) -> ProPDFPlacement {
        ProPDFPlacement(right: field == "logo" || field == "signature",
                        bottom: field == "footer" || field == "signature",
                        pages: field == "signature" ? .last : ["header","footer","logo"].contains(field) ? .all : .first)
    }
    mutating func setPlacement(_ placement: ProPDFPlacement?, for field: String) {
        guard Self.placementFields.contains(field) else { return }
        var values = placements ?? [:]
        values[field] = placement
        placements = values.isEmpty ? nil : values
    }
    var photosPerPage = 9
    var paper = "A4"
    var visibleFields: Set<String> = []
    var showHeader = false
    var showFooter = false
    var showLogo = false
    var showSignature = false
    var showPageNumbers = true
    static let photoCounts = [1, 2, 4, 6, 9, 12]
    static func grid(_ count: Int) -> (columns: Int, rows: Int) {
        switch count {
        case 1: return (1, 1)
        case 2: return (1, 2)
        case 6: return (2, 3)
        case 9: return (3, 3)
        case 12: return (3, 4)
        default: return (2, 2)
        }
    }
    // Optional so old saved preferences and review fingerprints remain decodable.
    var photoQuality: Int? = nil
    static let qualities = [50, 70, 85, 100]
    var resolvedPhotoQuality: Int {
        let value = photoQuality ?? 100
        return Self.qualities.contains(value) ? value : 100
    }
    var columns: Int { Self.grid(photosPerPage).columns }
    var rows: Int { Self.grid(photosPerPage).rows }
    var capacity: Int { columns * rows }
    static func pageCount(forPhotos count: Int, capacity: Int) -> Int {
        guard count > 0, capacity > 0 else { return 0 }
        return (count - 1) / capacity + 1
    }
    static func pageLabel(_ page: Int, total: Int) -> String { "\(page)/\(total)" }
    static func qualityTitle(_ language: String) -> String {
        let languages = ["en","fi","sv","nb","da","et","lv","lt","ru","de","fr","es","it","pl","nl","pt","cs","sk","hu","ro","bg","hr","sl","el","uk"]
        let titles = ["Photo quality","Kuvien laatu","Bildkvalitet","Bildekvalitet","Billedkvalitet","Fotode kvaliteet","Foto kvalitāte","Nuotraukų kokybė","Качество фотографий","Fotoqualität","Qualité des photos","Calidad de las fotos","Qualità foto","Jakość zdjęć","Fotokwaliteit","Qualidade das fotografias","Kvalita fotografií","Kvalita fotografií","Fényképminőség","Calitatea fotografiilor","Качество на снимките","Kvaliteta fotografija","Kakovost fotografij","Ποιότητα φωτογραφιών","Якість фотографій"]
        return titles[languages.firstIndex(of: language) ?? 0]
    }
    var isA3: Bool { paper == "A3" }
}

struct ProPreferences: Codable, Equatable {
    var profile = ProProfile()
    var pdf = ProPDFOptions()
    static var file: URL {
        ProAttachmentStore.directory.deletingLastPathComponent().appendingPathComponent("preferences.json")
    }
    static func load() throws -> Self {
        guard FileManager.default.fileExists(atPath: file.path) else { return Self() }
        return try JSONDecoder().decode(Self.self, from: Data(contentsOf: file))
    }
    func save() throws {
        try FileManager.default.createDirectory(at: Self.file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(self).write(to: Self.file, options: .atomic)
    }
}
