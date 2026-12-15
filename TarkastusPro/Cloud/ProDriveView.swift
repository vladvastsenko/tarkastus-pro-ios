import SwiftUI

struct ProDriveView: View {
    @EnvironmentObject private var store: ProStore
    var body: some View {
        Form {
            Section("Google Drive") {
                Text("Shared PDF folder: TarkastusPro_PDF")
                Text("Only completed PDF documents are exchanged. Draft previews are excluded.")
                NavigationLink("Shared PDFs") { ProSharedPDFView() }
                Link("Open Google Drive", destination: URL(string: "https://drive.google.com/drive/my-drive")!)
            }
            Section("Personal backups") {
                Text("TarkastusPro_Private_iOS")
                Text("Private iOS backups include editable drafts, attachments and personal settings, not the shared PDF archive.")
            }
            Section {
                Text("Connection is not enabled yet. A separate Pro iOS OAuth client and Premium entitlement must be configured before real transfers.")
                    .font(.footnote)
            }
        }.navigationTitle("Google Drive")
    }
}
