import Foundation

// Preparation happens only after the user picks Share in the finished-PDF
// chooser. It does not create an archive entry or contact a provider.
struct ProFinishedPDFShare: Identifiable {
    let id: UUID
    let url: URL
    private let folder: URL

    static func stage(_ bytes: Data, name: String,
                      root: URL = FileManager.default.temporaryDirectory) throws -> Self {
        guard ProPDFExchangePolicy.validPDF(bytes) else { throw CocoaError(.fileReadCorruptFile) }
        let id = UUID()
        let folder = root.appendingPathComponent("Pro-Share-" + id.uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
        do {
            let url = try ProPDFExchangePolicy.storeSnapshot(bytes, name: name, directory: folder)
            return Self(id: id, url: url, folder: folder)
        } catch {
            try? FileManager.default.removeItem(at: folder)
            throw error
        }
    }

    func cleanUp() { try? FileManager.default.removeItem(at: folder) }
}
