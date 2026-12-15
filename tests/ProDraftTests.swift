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
        print("Pro draft, archive, catalogue and preliminary evidence tests passed")
    }
}
