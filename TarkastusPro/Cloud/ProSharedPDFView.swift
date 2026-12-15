import SwiftUI
import PDFKit

struct ProSharedPDFView: View {
    var folder: URL? = nil
    @State private var entries: [URL] = []
    @State private var error: String?
    var body: some View {
        List {
            if let error { Text(error).foregroundStyle(.red) }
            ForEach(entries, id: \.self) { url in
                if (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true {
                    NavigationLink { ProSharedPDFView(folder: url) } label: { Label(url.lastPathComponent, systemImage: "folder") }
                } else {
                    NavigationLink {
                        Group {
                            if let document = PDFDocument(url: url), !document.isLocked {
                                ProPDFView(document: document)
                            } else { Text("Unreadable PDF") }
                        }
                        .navigationTitle(url.lastPathComponent)
                        .toolbar { ShareLink(item: url) }
                    } label: { Label(url.lastPathComponent, systemImage: "doc.richtext") }
                }
            }
        }
        .navigationTitle(folder?.lastPathComponent ?? "Shared PDFs")
        .onAppear {
            do {
                let root = try folder ?? ProSharedPDFArchive.directory()
                entries = try FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: [.isDirectoryKey, .isRegularFileKey, .isSymbolicLinkKey], options: [.skipsHiddenFiles]).filter {
                    guard ProPDFExchangePolicy.validName($0.lastPathComponent),
                          let v = try? $0.resourceValues(forKeys: [.isDirectoryKey, .isRegularFileKey, .isSymbolicLinkKey]), v.isSymbolicLink != true else { return false }
                    return v.isDirectory == true || (v.isRegularFile == true && ProPDFExchangePolicy.isPDF($0.lastPathComponent))
                }.sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
            } catch { self.error = error.localizedDescription }
        }
    }
}
