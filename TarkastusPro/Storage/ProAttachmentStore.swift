import Foundation

enum ProAttachmentKind: String, Codable, CaseIterable {
    case photo, before, after, plan, signature
    var fileExtension: String {
        switch self {
        case .plan: return "pdf"
        case .signature: return "png"
        default: return "jpg"
        }
    }
    var title: String {
        switch self {
        case .photo: return "Photo"
        case .before: return "Before installation"
        case .after: return "After installation"
        case .plan: return "Plan (PDF)"
        case .signature: return "Signature"
        }
    }
}

struct ProAttachment: Codable, Equatable, Identifiable {
    let id: UUID
    let kind: ProAttachmentKind
    let byteCount: Int
    var caption = ""
    var fileName: String { id.uuidString.lowercased() + "." + kind.fileExtension }
}

enum ProAttachmentStore {
    static let maxBytes = 20 * 1024 * 1024
    static var directory: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("TarkastusPro/evidence", isDirectory: true)
    }

    // Only generated UUIDs may identify files. Imports never use provider paths.
    static func write(_ data: Data, kind: ProAttachmentKind, directory root: URL = directory) throws -> ProAttachment {
        guard !data.isEmpty, data.count <= maxBytes else { throw CocoaError(.fileWriteOutOfSpace) }
        let item = ProAttachment(id: UUID(), kind: kind, byteCount: data.count)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try data.write(to: root.appendingPathComponent(item.fileName), options: [.withoutOverwriting])
        return item
    }

    static func read(_ item: ProAttachment, directory root: URL = directory) throws -> Data {
        guard item.byteCount > 0, item.byteCount <= maxBytes else { throw CocoaError(.fileReadCorruptFile) }
        let url = root.appendingPathComponent(item.fileName)
        let info = try url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey])
        guard info.isRegularFile == true, info.isSymbolicLink != true, info.fileSize == item.byteCount else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let data = try Data(contentsOf: url)
        guard data.count == item.byteCount else { throw CocoaError(.fileReadCorruptFile) }
        return data
    }
}
