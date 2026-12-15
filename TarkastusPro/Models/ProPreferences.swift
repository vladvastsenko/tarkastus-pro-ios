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

struct ProPDFOptions: Codable, Equatable {
    var photosPerPage = 9
    var paper = "A4"
    var visibleFields: Set<String> = []
    var showHeader = false
    var showFooter = false
    var showLogo = false
    var showSignature = false
    var showPageNumbers = true
    var columns: Int { photosPerPage == 4 ? 2 : 3 }
    var capacity: Int { columns * columns }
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
