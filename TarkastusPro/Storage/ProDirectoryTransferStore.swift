import Foundation

// Values passed into this adapter must come from a fully authenticated, checked
// VLADIXFR envelope. This module does not open files from document providers.
private func sameDirectoryText(_ lhs: String, _ rhs: String) -> Bool {
    lhs.utf8.elementsEqual(rhs.utf8)
}

struct ProTransferDirectory: Codable, Equatable {
    struct Inspector: Codable, Equatable {
        let id: UUID
        let name: String
        let certificateNumber: String
        let phone: String
        let email: String
        static func == (lhs: Self, rhs: Self) -> Bool {
            lhs.id == rhs.id && zip([lhs.name, lhs.certificateNumber, lhs.phone, lhs.email],
                                    [rhs.name, rhs.certificateNumber, rhs.phone, rhs.email])
                .allSatisfy { sameDirectoryText($0.0, $0.1) }
        }
    }
    struct Client: Codable, Equatable {
        let id: UUID
        let name: String
        let businessId: String
        let address: String
        let postalCode: String
        let city: String
        let contactPerson: String
        let phone: String
        let email: String
        static func == (lhs: Self, rhs: Self) -> Bool {
            lhs.id == rhs.id &&
            zip([lhs.name, lhs.businessId, lhs.address, lhs.postalCode, lhs.city, lhs.contactPerson, lhs.phone, lhs.email],
                [rhs.name, rhs.businessId, rhs.address, rhs.postalCode, rhs.city, rhs.contactPerson, rhs.phone, rhs.email])
                .allSatisfy { sameDirectoryText($0.0, $0.1) }
        }
    }
    struct Site: Codable, Equatable {
        struct Field: Codable, Equatable {
            let id: UUID
            let label: String
            static func == (lhs: Self, rhs: Self) -> Bool {
                lhs.id == rhs.id && sameDirectoryText(lhs.label, rhs.label)
            }
        }
        let id: UUID
        let clientId: UUID
        let name: String
        let address: String
        private let wireFieldDefinitions: [Field]?
        var fieldDefinitions: [Field] { wireFieldDefinitions ?? [] }

        enum CodingKeys: String, CodingKey {
            case id, clientId, name, address
            case wireFieldDefinitions = "fieldDefinitions"
        }
        init(id: UUID, clientId: UUID, name: String, address: String, fieldDefinitions: [Field] = []) {
            self.id = id
            self.clientId = clientId
            self.name = name
            self.address = address
            wireFieldDefinitions = fieldDefinitions
        }
        static func == (lhs: Self, rhs: Self) -> Bool {
            lhs.id == rhs.id && lhs.clientId == rhs.clientId && sameDirectoryText(lhs.name, rhs.name) &&
            sameDirectoryText(lhs.address, rhs.address) && lhs.fieldDefinitions == rhs.fieldDefinitions
        }
    }
    var inspectors: [Inspector]
    var clients: [Client]
    var sites: [Site]

    static let empty = Self(inspectors: [], clients: [], sites: [])
    var count: Int { inspectors.count + clients.count + sites.count }
    func sorted() -> Self {
        Self(inspectors: inspectors.sorted { $0.id.uuidString < $1.id.uuidString },
             clients: clients.sorted { $0.id.uuidString < $1.id.uuidString },
             sites: sites.sorted { $0.id.uuidString < $1.id.uuidString })
    }

    fileprivate func validate() throws {
        guard count <= 10_000 else { throw ProDirectoryTransferError.invalidRecords }
        func unique(_ ids: [UUID]) throws {
            guard Set(ids).count == ids.count else { throw ProDirectoryTransferError.duplicateID }
        }
        func valid(_ strings: [String]) throws {
            guard strings.allSatisfy({ $0.utf8.count <= 4_096 && !$0.utf8.contains(0) }) else {
                throw ProDirectoryTransferError.invalidRecords
            }
        }
        try unique(inspectors.map(\.id))
        try unique(clients.map(\.id))
        try unique(sites.map(\.id))
        let clientIDs = Set(clients.map(\.id))
        for value in inspectors {
            try valid([value.name, value.certificateNumber, value.phone, value.email])
        }
        for value in clients {
            try valid([value.name, value.businessId, value.address, value.postalCode, value.city,
                       value.contactPerson, value.phone, value.email])
        }
        var remainingFields = 10_000
        for value in sites {
            guard clientIDs.contains(value.clientId) else { throw ProDirectoryTransferError.missingClient }
            guard value.fieldDefinitions.count <= remainingFields else { throw ProDirectoryTransferError.invalidRecords }
            remainingFields -= value.fieldDefinitions.count
            try valid([value.name, value.address])
            try unique(value.fieldDefinitions.map(\.id))
            for field in value.fieldDefinitions { try valid([field.label]) }
        }
    }
}

// Records envelope for the agreed shared Tarkastus directory layout.
struct ProDirectoryRecords: Codable, Equatable {
    let schemaVersion: Int
    let application: String
    let inspectors: [ProTransferDirectory.Inspector]
    let clients: [ProTransferDirectory.Client]
    let sites: [ProTransferDirectory.Site]

    var directory: ProTransferDirectory {
        ProTransferDirectory(inspectors: inspectors, clients: clients, sites: sites)
    }
}

enum ProDirectoryTransferError: Error, Equatable {
    case unsupportedProduct, unsupportedSchema, unexpectedAttachment, invalidRecords
    case duplicateID, missingClient, conflictingID, destinationChanged
}

@MainActor
final class ProDirectoryTransferStore {
    private struct Storage: Codable {
        let version: Int
        let revision: UUID
        let records: ProTransferDirectory
    }
    struct Preview {
        let inserted: Int
        let identicalSkipped: Int
        fileprivate let source: ProTransferDirectory
        fileprivate let destination: URL
        fileprivate let revision: UUID?
    }
    static let appID = "tarkastus.pro"
    static let appSchema = 1
    static let maxRecordBytes = 4 * 1024 * 1024
    private let file: URL

    init(root: URL = ProLocalState.root) {
        file = root.appendingPathComponent("transfer-directory-v1.json").standardizedFileURL
    }

    func exportDirectory() throws -> ProDirectoryRecords {
        let directory = try read()?.records ?? .empty
        return ProDirectoryRecords(schemaVersion: Self.appSchema, application: Self.appID,
                                   inspectors: directory.inspectors, clients: directory.clients, sites: directory.sites)
    }

    func preview(authenticated records: ProDirectoryRecords, appID: String, appSchema: Int,
                 attachmentCount: Int) throws -> Preview {
        guard appID == Self.appID, records.application == appID else { throw ProDirectoryTransferError.unsupportedProduct }
        guard appSchema == Self.appSchema, records.schemaVersion == appSchema else { throw ProDirectoryTransferError.unsupportedSchema }
        guard attachmentCount == 0 else { throw ProDirectoryTransferError.unexpectedAttachment }
        let source = records.directory
        try source.validate()
        try Self.checkEncodedSize(source)
        let current = try read()
        let next = try Self.merge(current?.records ?? .empty, source)
        let inserted = next.count - (current?.records.count ?? 0)
        return Preview(inserted: inserted, identicalSkipped: source.count - inserted,
                       source: source, destination: file, revision: current?.revision)
    }

    // Only the dedicated directory state is committed, never a native Pro backup.
    @discardableResult
    func commit(_ preview: Preview) throws -> ProTransferDirectory {
        guard preview.destination == file else { throw ProDirectoryTransferError.destinationChanged }
        let current = try read()
        guard current?.revision == preview.revision else { throw ProDirectoryTransferError.destinationChanged }
        let next = try Self.merge(current?.records ?? .empty, preview.source)
        guard preview.inserted > 0 else { return next }
        let bytes = try JSONEncoder().encode(Storage(version: 1, revision: UUID(), records: next))
        guard bytes.count <= Self.maxRecordBytes else { throw ProDirectoryTransferError.invalidRecords }
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try bytes.write(to: file, options: [.atomic, .completeFileProtection])
        return next
    }

    private func read() throws -> Storage? {
        guard FileManager.default.fileExists(atPath: file.path) else { return nil }
        let metadata = try file.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey])
        guard metadata.isRegularFile == true, metadata.isSymbolicLink != true,
              let size = metadata.fileSize, size <= Self.maxRecordBytes else {
            throw ProDirectoryTransferError.invalidRecords
        }
        let data = try Data(contentsOf: file)
        guard data.count <= Self.maxRecordBytes else { throw ProDirectoryTransferError.invalidRecords }
        let state = try JSONDecoder().decode(Storage.self, from: data)
        guard state.version == 1 else { throw ProDirectoryTransferError.unsupportedSchema }
        try state.records.validate()
        return state
    }

    private static func checkEncodedSize(_ records: ProTransferDirectory) throws {
        let data = try JSONEncoder().encode(Storage(version: 1, revision: UUID(), records: records))
        guard data.count <= maxRecordBytes else { throw ProDirectoryTransferError.invalidRecords }
    }

    private static func merge(_ destination: ProTransferDirectory, _ source: ProTransferDirectory) throws -> ProTransferDirectory {
        func union<T: Equatable>(_ dst: [T], _ src: [T], _ id: KeyPath<T, UUID>) throws -> [T] {
            var values = Dictionary(uniqueKeysWithValues: dst.map { ($0[keyPath: id], $0) })
            for record in src {
                let key = record[keyPath: id]
                if let existing = values[key] {
                    guard existing == record else { throw ProDirectoryTransferError.conflictingID }
                } else {
                    values[key] = record
                }
            }
            return Array(values.values)
        }
        let result = try ProTransferDirectory(inspectors: union(destination.inspectors, source.inspectors, \.id),
                                              clients: union(destination.clients, source.clients, \.id),
                                              sites: union(destination.sites, source.sites, \.id)).sorted()
        try result.validate()
        try checkEncodedSize(result)
        return result
    }
}
