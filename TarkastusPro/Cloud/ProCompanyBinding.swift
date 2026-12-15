import Foundation

struct ProCompanyBinding: Codable, Equatable {
    let identity: String
    let folder: String
    let name: String
    static func validate(existing: Data, identity: String, folder: String) throws {
        guard !identity.isEmpty, !folder.isEmpty, folder != "root" else { throw DriveError.invalidName }
        if !existing.isEmpty {
            let bound = try JSONDecoder().decode(Self.self, from: existing)
            guard bound.identity == identity, bound.folder == folder else { throw DriveError.invalidName }
        }
    }
    static func folderID(_ raw: String) throws -> String {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        var id = text
        if let url = URL(string: text), url.scheme == "https", url.host == "drive.google.com" {
            let parts = url.pathComponents
            if let index = parts.firstIndex(of: "folders"), parts.indices.contains(index + 1) { id = parts[index + 1] }
            else { id = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first(where: { $0.name == "id" })?.value ?? "" }
        }
        guard id.range(of: "^[A-Za-z0-9_-]+$", options: .regularExpression) != nil, id != "root" else { throw DriveError.invalidName }
        return id
    }
}
