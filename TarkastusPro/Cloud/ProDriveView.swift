import SwiftUI
import GoogleSignIn
import UIKit
import UniformTypeIdentifiers

enum ProDriveConfig {
    static var clientID: String? {
        guard let id = Bundle.main.object(forInfoDictionaryKey: "GIDClientID") as? String,
              id.range(of: #"^[0-9]+-[A-Za-z0-9]+\.apps\.googleusercontent\.com$"#, options: .regularExpression) != nil else { return nil }
        let reversed = id.components(separatedBy: ".").reversed().joined(separator: ".")
        let types = Bundle.main.object(forInfoDictionaryKey: "CFBundleURLTypes") as? [[String: Any]] ?? []
        guard types.contains(where: { ($0["CFBundleURLSchemes"] as? [String])?.contains(reversed) == true }) else { return nil }
        return id
    }
    static var enabled: Bool {
#if DEBUG
        return clientID != nil
#else
        return false
#endif
    }
}

struct ProBackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data
    init(data: Data = Data()) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        guard let bytes = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        data = bytes
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

struct ProDriveView: View {
    @EnvironmentObject private var store: ProStore
    @EnvironmentObject private var premium: ProPremium
    @AppStorage("proCompanyBindingV1") private var binding = Data()
    @AppStorage("appLanguage") private var language = "en"
    @State private var exportScope = ProReportGroupScope.all
    @State private var pendingScoped = false
    @State private var email = ""
    @State private var folderInput = ""
    @State private var folder: DriveClient.SharedFolder?
    @State private var notice = ""
    @State private var busy = false
    @State private var confirmation = false
    @State private var backupConfirmation = false
    @State private var exporting = false
    @State private var importing = false
    @State private var pendingRestore: Data?
    @State private var pendingCompany: ProCompanyBinding?
    @State private var confirmRestore = false
    @State private var backups: [DriveItem] = []
    @State private var selectedBackup = ""
    @State private var document = ProBackupDocument()
    private let scope = "https://www.googleapis.com/auth/drive"
    private var bound: ProCompanyBinding? { try? JSONDecoder().decode(ProCompanyBinding.self, from: binding) }

    var body: some View {
        Form {
            Section("Google Drive") {
                Text("Shared PDF folder: TarkastusPro_PDF")
                Text("Only completed PDF documents are exchanged. Draft previews are excluded.")
                NavigationLink("Shared PDFs") { ProSharedPDFView() }
                Link("Open Google Drive", destination: URL(string: "https://drive.google.com/drive/my-drive")!)
                if ProDriveConfig.enabled && premium.canUseDrive {
                    Text("Development connection — test Google account only. Production access is disabled.").font(.caption)
                    if !email.isEmpty { Text(email) }
                    Button("Connect Google Drive") { connect() }
                    Button("Disconnect", role: .destructive) {
                        GIDSignIn.sharedInstance.signOut()
                        email = ""; folder = nil; folderInput = bound?.folder ?? ""
                    }.disabled(email.isEmpty)
                    if let bound { Text(bound.name).font(.headline) }
                    TextField("Shared folder link or ID", text: $folderInput)
                        .textInputAutocapitalization(.never).autocorrectionDisabled().disabled(bound != nil)
                        .onChange(of: folderInput) { _ in folder = nil }
                    Button("Check folder") { checkFolder() }.disabled(email.isEmpty || folderInput.isEmpty)
                    if let folder { Text(folder.name).font(.headline) }
                    Button("Synchronize PDFs") { confirmation = true }.disabled(folder == nil)
                } else if !premium.hasPremium {
                    NavigationLink("Premium") { ProPremiumView() }
                } else {
                    Text("A separate Pro iOS OAuth client and Premium configuration are required before connection is enabled.").font(.footnote)
                }
            }
            if premium.canUseLocalBackups {
                Section("Personal backups") {
                    Text("TarkastusPro_Private_iOS")
                    Text("Backups contain editable drafts, attachments and personal settings. They are not encrypted; keep them private.")
                    if premium.canUseLocalBackups {
                        ProBackupScopePicker(scope: $exportScope, drafts: store.archive.drafts, language: language)
                        if exportScope.isScoped {
                            Text("A group copy includes its editable reports and dependencies, not global settings. Import adds reports without replacing existing data.").font(.caption)
                        }
                        Text("In Files, choose On My iPhone, On My iPad, or your private Google Drive if available.").font(.caption)
                    }
                    Button("Export local backup") {
                        do {
                            document = ProBackupDocument(data: try backupData())
                            exporting = true
                        } catch { notice = error.localizedDescription }
                    }.disabled(!premium.canUseLocalBackups || !store.available || !store.preferencesAvailable)
                    if ProDriveConfig.enabled && premium.canUseDrive {
                        Button("Save private backup to Drive") { backupConfirmation = true }
                            .disabled(email.isEmpty || !store.available || !store.preferencesAvailable)
                    }
                    Button("Restore local backup") { importing = true }
                        .disabled(!premium.canUseLocalBackups || !store.available || !store.preferencesAvailable || !binding.isEmpty)
                    if ProDriveConfig.enabled && premium.canUseDrive {
                        Button("List private backups") { loadBackups() }.disabled(email.isEmpty)
                        Picker("Backup", selection: $selectedBackup) {
                            Text("Choose backup").tag("")
                            ForEach(backups, id: \.id) { item in Text(item.name).tag(item.id) }
                        }
                        Button("Restore selected backup") { downloadBackup() }
                            .disabled(email.isEmpty || selectedBackup.isEmpty)
                    }
                    Text("Full restore requires an empty report archive. Group import never overwrites existing reports or settings.").font(.caption)
                }
            }
            if busy { ProgressView() }
            if !notice.isEmpty { Text(notice).font(.footnote) }
        }
        .navigationTitle("Google Drive")
        .disabled(busy)
        .onAppear { folderInput = bound?.folder ?? "" }
        .confirmationDialog("Synchronize with this company folder?", isPresented: $confirmation, titleVisibility: .visible) {
            Button("Synchronize") { synchronize() }
        } message: { Text(folder?.name ?? "") }
        .confirmationDialog("Upload a private, unencrypted backup?", isPresented: $backupConfirmation, titleVisibility: .visible) {
            Button("Create backup") { uploadBackup() }
        } message: { Text("Only your personal Google Drive folder will be used.") }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            do {
                guard premium.canUseLocalBackups, binding.isEmpty else { throw DriveError.invalidName }
                let url = try result.get()
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? -1
                guard size > 0, size <= ProPrivateBackup.maxBytes else { throw CocoaError(.fileReadTooLarge) }
                let bytes = try Data(contentsOf: url)
                let checked = try ProPrivateBackup.read(bytes)
                guard checked.group != nil || store.archive.drafts.isEmpty else { throw DriveError.invalidName }
                pendingScoped = checked.group != nil
                pendingRestore = bytes; pendingCompany = nil; confirmRestore = true
            } catch { notice = error.localizedDescription }
        }
        .confirmationDialog(pendingScoped ? "Import reports from this group copy?" : "Restore backup into this empty archive?", isPresented: $confirmRestore, titleVisibility: .visible) {
            Button(pendingScoped ? "Import group" : "Restore") { applyRestore() }
            Button("Cancel", role: .cancel) { pendingRestore = nil; pendingCompany = nil; pendingScoped = false }
        } message: {
            Text(pendingScoped ? "Existing reports and settings will not be overwritten." : "Current personal settings will be saved in a recovery copy before restoration.")
        }
        .fileExporter(isPresented: $exporting, document: document, contentType: .json, defaultFilename: "TarkastusPro-iOS-" + UUID().uuidString) { result in
            switch result {
            case .success: notice = "Local backup saved."
            case .failure(let error): notice = error.localizedDescription
            }
            document = ProBackupDocument()
        }
    }

    private func backupData() throws -> Data {
        guard premium.canUseLocalBackups, store.available, store.preferencesAvailable else { throw CocoaError(.fileReadCorruptFile) }
        let data = try ProPrivateBackup.create(archive: store.archive, preferences: store.preferences, scope: exportScope)
        _ = try ProPrivateBackup.read(data)
        return data
    }
    private func connect() {
        run {
            guard let id = ProDriveConfig.clientID, let presenter = presenter() else { throw DriveError.invalidResponse }
            GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: id)
            let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: presenter, hint: nil, additionalScopes: [scope])
            guard result.user.grantedScopes?.contains(scope) == true, let identity = result.user.userID, !identity.isEmpty else { throw DriveError.invalidResponse }
            if !binding.isEmpty {
                guard let bound, bound.identity == identity else { GIDSignIn.sharedInstance.signOut(); email = ""; throw DriveError.invalidName }
            }
            email = result.user.profile?.email ?? identity
            folder = nil
        }
    }
    private func presenter() -> UIViewController? {
        let window = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            .filter { $0.activationState == .foregroundActive }.flatMap { $0.windows }.first(where: { $0.isKeyWindow })
        var controller = window?.rootViewController
        while let next = controller?.presentedViewController { controller = next }
        return controller
    }
    private func client() async throws -> (DriveClient, String) {
        guard ProDriveConfig.enabled, premium.canUseDrive, let user = GIDSignIn.sharedInstance.currentUser, user.grantedScopes?.contains(scope) == true else { throw DriveError.invalidResponse }
        let refreshed = try await user.refreshTokensIfNeeded()
        guard let identity = refreshed.userID, !identity.isEmpty else { throw DriveError.invalidResponse }
        if !binding.isEmpty { guard let bound, bound.identity == identity else { throw DriveError.invalidName } }
        return (DriveClient(accessToken: refreshed.accessToken.tokenString), identity)
    }
    private func checkFolder() {
        run {
            let (client, identity) = try await client()
            let id = try ProCompanyBinding.folderID(folderInput)
            let selected = try await client.writableCompanyFolder(id)
            try await client.excludePrivateBackupFolder(selected.id)
            try ProCompanyBinding.validate(existing: binding, identity: identity, folder: selected.id)
            folder = selected
        }
    }
    private func synchronize() {
        guard let folder else { return }
        run {
            let (client, identity) = try await client()
            let verified = try await client.writableCompanyFolder(folder.id)
            try await client.excludePrivateBackupFolder(verified.id)
            try ProCompanyBinding.validate(existing: binding, identity: identity, folder: verified.id)
            if binding.isEmpty { binding = try JSONEncoder().encode(ProCompanyBinding(identity: identity, folder: verified.id, name: verified.name)) }
            guard premium.canUseDrive else { throw DriveError.invalidResponse }
            notice = try await ProPDFSync.sync(client: client, company: verified.id, account: identity)
        }
    }
    private func uploadBackup() {
        run {
            let (client, identity) = try await client()
            let excluding = bound?.folder ?? folder?.id ?? ""
            let destination = try await client.privateBackupFolder(excluding: excluding)
            let payload = try backupData()
            let envelope = ProBackupEnvelope(version: 1, identity: identity, company: bound, payload: payload, checksum: ProDigest.hash(payload))
            let bytes = try JSONEncoder().encode(envelope)
            let name = "TarkastusPro-iOS-" + UUID().uuidString + ".json"
            try await client.validatePrivateFolder(destination, excluding: excluding)
            guard premium.canUseDrive else { throw DriveError.invalidResponse }
            let id = try await client.upload(name: name, parent: destination, data: bytes, mimeType: "application/json")
            try await client.validatePrivateBackupFile(id, in: destination)
            let verified = try await client.download(id: id)
            guard ProDigest.hash(verified) == ProDigest.hash(bytes) else { throw DriveError.invalidResponse }
            notice = "Private backup saved and verified."
        }
    }
    private func loadBackups() {
        run {
            let (client, _) = try await client()
            let destination = try await client.privateBackupFolder(excluding: bound?.folder ?? "")
            backups = try await client.children(of: destination).filter {
                $0.mimeType == "application/json" && $0.name.hasPrefix("TarkastusPro-iOS-") && $0.name.hasSuffix(".json")
            }.sorted { $0.name > $1.name }
            selectedBackup = ""
        }
    }
    private func downloadBackup() {
        run {
            let (client, identity) = try await client()
            let destination = try await client.privateBackupFolder(excluding: bound?.folder ?? "")
            let id = selectedBackup
            guard backups.contains(where: { $0.id == id }) else { throw DriveError.invalidName }
            try await client.validatePrivateBackupFile(id, in: destination)
            let data = try await client.download(id: id)
            guard data.count <= 90 * 1024 * 1024 else { throw CocoaError(.fileReadTooLarge) }
            let envelope = try JSONDecoder().decode(ProBackupEnvelope.self, from: data)
            guard envelope.version == 1, envelope.identity == identity, ProDigest.hash(envelope.payload) == envelope.checksum,
                  envelope.company == nil || envelope.company?.identity == identity else { throw DriveError.invalidName }
            if !binding.isEmpty {
                guard let bound, bound.folder == envelope.company?.folder, bound.identity == identity else { throw DriveError.invalidName }
            }
            if let company = envelope.company { try await client.excludePrivateBackupFolder(company.folder) }
            let checked = try ProPrivateBackup.read(envelope.payload)
            guard checked.group != nil || store.archive.drafts.isEmpty else { throw DriveError.invalidName }
            pendingScoped = checked.group != nil
            pendingRestore = envelope.payload; pendingCompany = envelope.company; confirmRestore = true
        }
    }
    private func applyRestore() {
        guard premium.canUseLocalBackups, let data = pendingRestore else { return }
        let previous = binding
        defer { pendingRestore = nil; pendingCompany = nil; pendingScoped = false }
        do {
            let checked = try ProPrivateBackup.read(data)
            if checked.group != nil {
                if let company = pendingCompany {
                    guard premium.canUseDrive, ProDriveConfig.enabled,
                          GIDSignIn.sharedInstance.currentUser?.userID == company.identity else { throw DriveError.invalidName }
                    try ProCompanyBinding.validate(existing: binding, identity: company.identity, folder: company.folder)
                } else if !binding.isEmpty { throw DriveError.invalidName }
                try store.restoreBackup(data)
                notice = "Group imported. Existing reports and settings were preserved."
                return
            }
            guard store.archive.drafts.isEmpty else { throw DriveError.invalidName }
            if let company = pendingCompany {
                guard premium.canUseDrive, ProDriveConfig.enabled,
                      GIDSignIn.sharedInstance.currentUser?.userID == company.identity else { throw DriveError.invalidName }
                try ProCompanyBinding.validate(existing: binding, identity: company.identity, folder: company.folder)
                if binding.isEmpty {
                    let root = try ProSharedPDFArchive.directory()
                    guard try FileManager.default.contentsOfDirectory(atPath: root.path).isEmpty else { throw DriveError.invalidName }
                    binding = try JSONEncoder().encode(company)
                }
            } else if !binding.isEmpty { throw DriveError.invalidName }
            try store.restoreBackup(data)
            folderInput = bound?.folder ?? ""; folder = nil
            notice = "Backup restored. Previous settings preserved in a recovery copy."
        } catch {
            binding = previous
            notice = error.localizedDescription
        }
    }
    private func run(_ action: @escaping @MainActor () async throws -> Void) {
        guard !busy, ProDriveConfig.enabled, premium.canUseDrive else { return }
        busy = true; notice = ""
        Task { @MainActor in
            defer { busy = false }
            do { try await action() }
            catch { notice = error.localizedDescription }
        }
    }
}

struct ProBackupEnvelope: Codable {
    let version: Int
    let identity: String
    let company: ProCompanyBinding?
    let payload: Data
    let checksum: String
}
