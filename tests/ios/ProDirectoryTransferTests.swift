import XCTest
@testable import TarkastusPro

final class ProDirectoryTransferTests: XCTestCase {
    @MainActor
    func testImportRelaunchAndIdenticalSkipLeaveExistingProductFilesUnchanged() throws {
        let root = try makeRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let untouched = ["state-v1.json", "drafts.json", "preferences.json", "drive-binding.json"]
        for file in untouched {
            try Data(file.utf8).write(to: root.appendingPathComponent(file))
        }
        let p = payload()
        let store = ProDirectoryTransferStore(root: root)
        let before = try store.exportDirectory()
        XCTAssertEqual(before.directory.count, 0)
        let preview = try store.preview(authenticated: p, appID: p.application, appSchema: 1, attachmentCount: 0)
        XCTAssertEqual(preview.inserted, 3)
        XCTAssertFalse(FileManager.default.fileExists(atPath: root.appendingPathComponent("transfer-directory-v1.json").path))
        _ = try store.commit(preview)
        let reopened = ProDirectoryTransferStore(root: root)
        let exported = try reopened.exportDirectory()
        XCTAssertEqual(exported, p)
        XCTAssertEqual(exported.sites.first?.clientId, exported.clients.first?.id)
        XCTAssertEqual(exported.sites.first?.fieldDefinitions.first?.id, p.sites.first?.fieldDefinitions.first?.id)
        let raw = root.appendingPathComponent("transfer-directory-v1.json")
        let bytes = try Data(contentsOf: raw)
        let again = try reopened.preview(authenticated: p, appID: p.application, appSchema: 1, attachmentCount: 0)
        XCTAssertEqual(again.identicalSkipped, 3)
        XCTAssertEqual(again.inserted, 0)
        _ = try reopened.commit(again)
        XCTAssertEqual(try Data(contentsOf: raw), bytes)
        for file in untouched {
            XCTAssertEqual(try Data(contentsOf: root.appendingPathComponent(file)), Data(file.utf8))
        }
    }

    @MainActor
    func testRejectsBrokenLinksDuplicateIDsChangedExistingAndStalePreview() throws {
        let root = try makeRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let p = payload()
        let store = ProDirectoryTransferStore(root: root)
        func preview(_ values: ProDirectoryRecords, app: String = "tarkastus.pro",
                     schema: Int = 1, attachments: Int = 0) throws -> ProDirectoryTransferStore.Preview {
            try store.preview(authenticated: values, appID: app, appSchema: schema, attachmentCount: attachments)
        }
        func expect(_ error: ProDirectoryTransferError, _ operation: () throws -> Void,
                    file: StaticString = #filePath, line: UInt = #line) {
            XCTAssertThrowsError(try operation(), file: file, line: line) {
                XCTAssertEqual($0 as? ProDirectoryTransferError, error, file: file, line: line)
            }
        }
        expect(.unsupportedProduct) { _ = try preview(p, app: "tarkastus.cloud") }
        expect(.unsupportedSchema) { _ = try preview(p, schema: 2) }
        expect(.unexpectedAttachment) { _ = try preview(p, attachments: 1) }
        expect(.missingClient) {
            _ = try preview(ProDirectoryRecords(schemaVersion: 1, application: p.application,
                                                inspectors: p.inspectors, clients: [], sites: p.sites))
        }
        expect(.duplicateID) {
            _ = try preview(ProDirectoryRecords(schemaVersion: 1, application: p.application,
                                                inspectors: p.inspectors, clients: p.clients + p.clients, sites: p.sites))
        }
        let pending = try preview(p)
        _ = try store.commit(try preview(p))
        expect(.destinationChanged) { _ = try store.commit(pending) }
        let existing = p.inspectors[0]
        let conflicting = ProTransferDirectory.Inspector(id: existing.id, name: "Changed", certificateNumber: "",
                                                         phone: "", email: "")
        expect(.conflictingID) {
            _ = try preview(ProDirectoryRecords(schemaVersion: 1, application: p.application,
                                                inspectors: [conflicting], clients: [], sites: []))
        }
        // Identical displayed names with different IDs remain two clients.
        let other = payload()
        _ = try store.commit(try preview(other))
        let all = try store.exportDirectory()
        XCTAssertEqual(all.clients.count, 2)
        XCTAssertEqual(Set(all.clients.map(\.name)), ["Same company"])
        XCTAssertEqual(Set(all.sites.map(\.clientId)), Set(all.clients.map(\.id)))
    }

    private func makeRoot() throws -> URL {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        return root
    }

    private func payload() -> ProDirectoryRecords {
        let client = ProTransferDirectory.Client(id: UUID(), name: "Same company", businessId: "123",
                                                 address: "Street", postalCode: "00100", city: "Helsinki",
                                                 contactPerson: "Person", phone: "+358", email: "example@example.test")
        let inspector = ProTransferDirectory.Inspector(id: UUID(), name: "Inspector", certificateNumber: "XYZ",
                                                       phone: "", email: "")
        let site = ProTransferDirectory.Site(id: UUID(), clientId: client.id, name: "Same site", address: "Street 2",
                                             fieldDefinitions: [.init(id: UUID(), label: "Apartment")])
        return ProDirectoryRecords(schemaVersion: 1, application: "tarkastus.pro", inspectors: [inspector],
                                   clients: [client], sites: [site])
    }
}
