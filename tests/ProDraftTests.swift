import Foundation

@main
struct ProDraftTests {
    static func main() throws {
        var fire = ProDraft(kind: .firestop)
        fire.addFireEntry()
        fire.addFireEntry()
        fire.fireEntries.removeFirst()
        fire.addFireEntry()
        precondition(fire.fireEntries.map(\.number) == [2, 3])
        precondition(fire.fireEntries.allSatisfy { $0.values["result"] == "pending" })
        var moisture = ProDraft(kind: .moisture)
        moisture.addMoisturePoint()
        moisture.moisturePoints[0].addReading()
        precondition(moisture.moisturePoints[0].readings.map(\.number) == [1, 2])
        moisture.moisturePoints[0].readings[0].values["value"] = "documented value"
        moisture.moisturePoints[0].addReading()
        precondition(moisture.moisturePoints[0].readings[2].values["value"] == nil)
        precondition(ProSchema.units(for: "surface") == ["index", "deviceMass"])
        precondition(ProSchema.units(for: "borehole") == ["rh"])
        precondition(ProSchema.units(for: "unknown").isEmpty)
        precondition(ProSchema.fireEntry.contains("etaDetail") && ProSchema.moistureReading.contains("uncertainty"))
        let decoded = try JSONDecoder().decode(ProDraft.self, from: JSONEncoder().encode(moisture))
        precondition(decoded == moisture)
        var archive = ProArchive()
        archive.upsert(fire)
        archive.upsert(moisture)
        archive.upsert(fire)
        precondition(archive.drafts.count == 2)
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = directory.appendingPathComponent("drafts.json")
        try archive.write(to: file)
        let loaded = try ProArchive.read(from: file)
        precondition(loaded.drafts == archive.drafts)
        try Data("invalid".utf8).write(to: file)
        do { _ = try ProArchive.read(from: file); fatalError("Corrupt archive accepted") } catch {}
        var entry = ProEvidenceEntry(number: 1, values: ["manufacturer": "Hilti", "product": "CFS-C P", "eta": "ETA 13/0335", "requiredEi": "EI 90", "documentedEi": "EI 60"])
        let issues = ProFireEvidence.issues(entry, site: "", inspector: "")
        precondition(issues.contains("site") && issues.contains("inspector"))
        precondition(issues.contains("eiBelow") && issues.contains("linearEta"))
        ProFireEvidence.updateProduct(&entry, key: "manufacturer", value: "Sewatek")
        precondition(entry.values["product"] == nil && entry.values["eta"] == nil && entry.values["result"] == "pending")
        precondition(ProCatalog.products(for: "vedeneriste", manufacturer: "Kiilto").contains("Kerafiber"))
        precondition(ProCatalog.manufacturers(for: "vedeneriste").count == 5)
        precondition(ProCatalog.fireProducts["Bison"]?.isEmpty == true)
        let evidenceDir = directory.appendingPathComponent("evidence")
        let bytes = Data([1, 2, 3])
        let photo = try ProAttachmentStore.write(bytes, kind: .photo, directory: evidenceDir)
        let signature = try ProAttachmentStore.write(bytes, kind: .signature, directory: evidenceDir)
        precondition(photo.fileName.hasSuffix(".jpg") && signature.fileName.hasSuffix(".png"))
        precondition(photo.id != signature.id)
        let stored = try ProAttachmentStore.read(photo, directory: evidenceDir)
        precondition(stored == bytes)
        try Data([1]).write(to: evidenceDir.appendingPathComponent(photo.fileName))
        do { _ = try ProAttachmentStore.read(photo, directory: evidenceDir); fatalError("Truncated attachment accepted") } catch {}
        var options = ProPDFOptions()
        precondition(options.capacity == 9)
        options.photosPerPage = 4
        options.paper = "A3"
        precondition(options.capacity == 4 && options.isA3)
        options.visibleFields.insert("email")
        let restored = try JSONDecoder().decode(ProPDFOptions.self, from: JSONEncoder().encode(options))
        precondition(restored == options)
        var profile = ProProfile()
        profile.firstName = "Test"
        var snap = ProDraft(kind: .waterproofing)
        snap.profileSnapshot = profile
        profile.firstName = "Changed"
        precondition(snap.profileSnapshot?.firstName == "Test")
        var marked = ProDraft(kind: .firestop)
        marked.addFireEntry()
        let plan = ProAttachment(id: UUID(), kind: .plan, byteCount: 123)
        marked.evidenceFiles = [plan]
        let target = marked.fireEntries[0].id
        marked.setPlanPin(target: target, plan: plan.id, page: 0, x: 0.25, y: 0.75)
        precondition(marked.validPlanPins.count == 1)
        marked.setPlanPin(target: target, plan: plan.id, page: 1, x: 0.5, y: 0.5)
        precondition(marked.validPlanPins.count == 1 && marked.validPlanPins[0].page == 1)
        marked.setPlanPin(target: target, plan: plan.id, page: 1, x: -1, y: 0.5)
        precondition(marked.validPlanPins[0].x == 0.5)
        marked.evidenceFiles = []
        precondition(marked.validPlanPins.isEmpty)
        precondition(ProPDFExchangePolicy.decide(local: "a", remote: "b") == .conflict)
        precondition(ProPDFExchangePolicy.decide(local: nil, remote: "b") == .download)
        precondition(!ProPDFExchangePolicy.isPDF("../x.pdf"))
        precondition(!ProPDFExchangePolicy.isPDF("tarkastus-pending-x.pdf"))
        let privateArchive = ProArchive()
        let backupBytes = try ProPrivateBackup.create(archive: privateArchive, preferences: ProPreferences(), root: evidenceDir)
        let verifiedBackup = try ProPrivateBackup.read(backupBytes)
        precondition(verifiedBackup.archive.drafts.isEmpty)
        let folderID = try ProCompanyBinding.folderID("https://drive.google.com/drive/folders/abc_123")
        precondition(folderID == "abc_123")
        let bound = ProCompanyBinding(identity: "account", folder: "one", name: "Company")
        let binding = try JSONEncoder().encode(bound)
        do { try ProCompanyBinding.validate(existing: binding, identity: "other", folder: "one"); fatalError("Cross-account binding accepted") } catch {}
        print("Pro local, plan, PDF exchange and backup tests passed")
    }
}
