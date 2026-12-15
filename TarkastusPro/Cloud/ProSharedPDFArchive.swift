import Foundation

// Only independently finished PDFs belong here. ProDraftPDF is never written here.
enum ProSharedPDFArchive {
    static func directory() throws -> URL {
        let root = try FileManager.default.url(for: .documentDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        let folder = root.appendingPathComponent("TarkastusPro/Raportit/PDF", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }
}
