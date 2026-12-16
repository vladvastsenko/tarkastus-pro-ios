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
        var deletionFixture = fire
        let removedEntryID = deletionFixture.fireEntries[0].id
        deletionFixture.removeFireEntry(removedEntryID)
        deletionFixture.addFireEntry()
        precondition(deletionFixture.fireEntries.map(\.number) == [3, 4])
        precondition(!deletionFixture.fireEntries.contains { $0.id == removedEntryID })
        var measurementDeletion = ProDraft(kind: .moisture)
        measurementDeletion.addMoisturePoint()
        measurementDeletion.addMoisturePoint()
        let removedPointID = measurementDeletion.moisturePoints[0].id
        measurementDeletion.removeMoisturePoint(removedPointID)
        measurementDeletion.addMoisturePoint()
        precondition(measurementDeletion.moisturePoints.map(\.number) == [2, 3])
        measurementDeletion.moisturePoints[0].addReading()
        let removedReadingID = measurementDeletion.moisturePoints[0].readings[0].id
        measurementDeletion.moisturePoints[0].removeReading(removedReadingID)
        measurementDeletion.moisturePoints[0].addReading()
        precondition(measurementDeletion.moisturePoints[0].readings.map(\.number) == [2, 3])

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
        var removalFixture = archive
        var dependent = ProDraft(kind: .finalReport)
        dependent.sourceReportIDs = [fire.id]
        removalFixture.upsert(dependent)
        precondition(!removalFixture.canRemove(fire.id))
        do { try removalFixture.remove(fire.id); fatalError("Referenced source removed") } catch {}
        precondition(removalFixture.drafts.count == 3)
        try removalFixture.remove(dependent.id)
        try removalFixture.remove(fire.id)
        precondition(removalFixture.drafts.map(\.id) == [moisture.id])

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
        var layout = ProPDFOptions()
        precondition(layout.placements == nil)
        let last = ProPDFOptions.defaultPlacement("signature")
        precondition(last.right && last.bottom && last.pages.visible(3,3) && !last.pages.visible(1,3))
        layout.setPlacement(last,for:"signature")
        layout.setPlacement(.init(right:false,bottom:false,pages:.first),for:"email")
        let decodedLayout = try JSONDecoder().decode(ProPDFOptions.self,from:JSONEncoder().encode(layout))
        precondition(decodedLayout == layout && decodedLayout.placements?["email"]?.pages == .first)
        layout.setPlacement(nil,for:"signature")
        layout.setPlacement(nil,for:"email")
        precondition(layout.placements == nil)
        precondition(options.capacity == 9)
        precondition(ProPDFOptions.pageCount(forPhotos: 0, capacity: 9) == 0)
        precondition(ProPDFOptions.pageCount(forPhotos: 9, capacity: 9) == 1)
        precondition(ProPDFOptions.pageCount(forPhotos: 10, capacity: 9) == 2)
        precondition(ProPDFOptions.pageCount(forPhotos: 25, capacity: 12) == 3)
        precondition(ProPDFOptions.pageLabel(2, total: 5) == "2/5")
        for count in ProPDFOptions.photoCounts {
            let grid = ProPDFOptions.grid(count)
            precondition(grid.columns * grid.rows == count)
        }
        let legacyOptions = try JSONDecoder().decode(ProPDFOptions.self, from: JSONEncoder().encode(options))
        precondition(legacyOptions.photoQuality == nil && legacyOptions.resolvedPhotoQuality == 100)
        options.photoQuality = 70
        precondition(options.resolvedPhotoQuality == 70)
        options.photoQuality = 1
        precondition(options.resolvedPhotoQuality == 100)
        options.photoQuality = nil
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
        // Cross-platform staging and draft names must never enter the finished PDF archive.
        for name in ["TARKASTUS-PENDING-x.PDF", "tarkastus-pdf-upload-x.pdf", "TARKASTUS-PDF-UPLOAD-x.PDF", "DRAFT-TarkastusPro-x.pdf", "draft-test.pdf", " report.pdf", "report.pdf ", "bad\nname.pdf", ".pdf", "nested/report.pdf"] {
            precondition(!ProPDFExchangePolicy.isPDF(name), "Unsafe shared PDF name: " + name)
        }
        for name in ["Report.PDF", "Отчёт.pdf", "Kohde 1.pdf", "Äänekoski.pdf"] {
            precondition(ProPDFExchangePolicy.isPDF(name), "Valid shared PDF name: " + name)
        }
        let privateArchive = ProArchive()
        let backupBytes = try ProPrivateBackup.create(archive: privateArchive, preferences: ProPreferences(), root: evidenceDir)
        let verifiedBackup = try ProPrivateBackup.read(backupBytes)
        precondition(verifiedBackup.archive.drafts.isEmpty)
        let folderID = try ProCompanyBinding.folderID("https://drive.google.com/drive/folders/abc_123")
        precondition(folderID == "abc_123")
        let bound = ProCompanyBinding(identity: "account", folder: "one", name: "Company")
        let binding = try JSONEncoder().encode(bound)
        do { try ProCompanyBinding.validate(existing: binding, identity: "other", folder: "one"); fatalError("Cross-account binding accepted") } catch {}
        let restoreRoot = directory.appendingPathComponent("restore")
        let emptyState = try ProLocalState.load(root: restoreRoot)
        var sourceArchive = ProArchive()
        sourceArchive.upsert(ProDraft(kind: .firestop))
        let restoreBytes = try ProPrivateBackup.create(archive: sourceArchive, preferences: ProPreferences(), root: evidenceDir)
        let restoredState = try ProLocalState.restore(restoreBytes, current: emptyState, root: restoreRoot)
        precondition(restoredState.archive.drafts.count == 1)
        let reread = try ProLocalState.load(root: restoreRoot)
        precondition(reread.archive.drafts == restoredState.archive.drafts)
        let staleSnapshot = ProLocalState(version: 1, archive: ProArchive(), preferences: ProPreferences())
        do {
            _ = try ProLocalState.restore(restoreBytes, current: staleSnapshot, root: restoreRoot)
            fatalError("Stale empty snapshot overwrote newer on-disk reports")
        } catch { }
        let preservedState = try ProLocalState.load(root: restoreRoot)
        precondition(preservedState.archive.drafts == restoredState.archive.drafts)
        do { _ = try ProLocalState.restore(restoreBytes, current: restoredState, root: restoreRoot); fatalError("Existing archive overwritten") } catch {}
        let photoRoot = directory.appendingPathComponent("restore-evidence-source")
        let attachment = try ProAttachmentStore.write(Data([1, 2, 3, 4]), kind: .photo, directory: photoRoot)
        var evidenceDraft = ProDraft(kind: .firestop)
        evidenceDraft.evidenceFiles = [attachment]
        var evidenceArchive = ProArchive()
        evidenceArchive.upsert(evidenceDraft)
        let evidenceBackup = try ProPrivateBackup.create(archive: evidenceArchive, preferences: ProPreferences(), root: photoRoot)
        let freshRoot = directory.appendingPathComponent("restore-with-evidence")
        let freshState = try ProLocalState.load(root: freshRoot)
        let freshRestored = try ProLocalState.restore(evidenceBackup, current: freshState, root: freshRoot)
        precondition(freshRestored.archive.drafts.first?.evidenceFiles == [attachment])
        let evidenceBytes = try ProAttachmentStore.read(attachment, directory: freshRoot.appendingPathComponent("evidence"))
        precondition(evidenceBytes == Data([1, 2, 3, 4]))
        let conflictRoot = directory.appendingPathComponent("restore-conflict")
        let conflictEvidence = conflictRoot.appendingPathComponent("evidence")
        try FileManager.default.createDirectory(at: conflictEvidence, withIntermediateDirectories: true)
        try Data([4, 3, 2, 1]).write(to: conflictEvidence.appendingPathComponent(attachment.fileName))
        let conflictState = try ProLocalState.load(root: conflictRoot)
        do { _ = try ProLocalState.restore(evidenceBackup, current: conflictState, root: conflictRoot); fatalError("Conflicting evidence overwritten") } catch {}
        let afterConflict = try ProLocalState.load(root: conflictRoot)
        precondition(afterConflict.archive.drafts.isEmpty)
        let preserved = try Data(contentsOf: conflictEvidence.appendingPathComponent(attachment.fileName))
        precondition(preserved == Data([4, 3, 2, 1]))
        do { // Isolate scoped-backup fixtures from legacy archive tests.
            var legacy = ProDraft(kind: .firestop)
            legacy.customer = "\n\t"
            legacy.site = ""
            var groupedA = ProDraft(kind: .waterproofing)
            groupedA.customer = " Client A "
            groupedA.site = "Same object"
            groupedA.evidenceFiles = [attachment]
            var groupedB = ProDraft(kind: .moisture)
            groupedB.customer = "Client B"
            groupedB.site = "Same object"
            var caseDistinct = ProDraft(kind: .freeform)
            caseDistinct.customer = "client a"
            caseDistinct.site = "Same object"
            var collection = ProDraft(kind: .finalReport)
            collection.customer = "Client A"
            collection.site = "Same object"
            collection.sourceReportIDs = [groupedA.id]
            let allReports = ProArchive(drafts: [collection, groupedA, groupedB, caseDistinct, legacy])
            let folders = ProReportGroups.folders(allReports.drafts)
            precondition(folders.count == 4 && folders.last?.name == nil && folders.last?.objects.first?.name == nil)
            precondition(folders.first(where: { $0.name == "Client A" })?.objects.first?.drafts.map(\.id) == [collection.id, groupedA.id])
            precondition(ProReportGroups.newSourceMatches(groupedA, target: collection))
            precondition(!ProReportGroups.newSourceMatches(groupedB, target: collection))
            precondition(!ProReportGroups.newSourceMatches(caseDistinct, target: collection))
            precondition(!ProReportGroups.newSourceMatches(legacy, target: collection))
            let scope = ProReportGroupScope.object(client: "Client A", site: "Same object")
            let bytes = try ProPrivateBackup.create(archive: allReports, preferences: ProPreferences(), root: photoRoot, scope: scope)
            let scoped = try ProPrivateBackup.read(bytes)
            precondition(scoped.version == 2 && scoped.group?.scope == scope)
            precondition(scoped.archive.drafts.map(\.id) == [collection.id, groupedA.id])
            precondition(scoped.attachments.map { $0.item } == [attachment])
            precondition(collection.sourceReportIDs == [groupedA.id])
            let mergeRoot = directory.appendingPathComponent("merge-group")
            var privatePreferences = ProPreferences()
            privatePreferences.profile.firstName = "Existing inspector"
            let original = ProLocalState(version: 1, archive: ProArchive(drafts: [legacy]), preferences: privatePreferences)
            try original.save(root: mergeRoot)
            let merged = try ProLocalState.restore(bytes, current: original, root: mergeRoot)
            precondition(merged.archive.drafts.map(\.id) == [legacy.id, collection.id, groupedA.id])
            precondition(merged.preferences == privatePreferences)
            let repeated = try ProLocalState.restore(bytes, current: merged, root: mergeRoot)
            precondition(repeated.archive.drafts == merged.archive.drafts)
            var conflicting = groupedA
            conflicting.notes = "Do not replace this edit"
            let divergent = ProLocalState(version: 1, archive: ProArchive(drafts: [conflicting]), preferences: privatePreferences)
            let divergentRoot = directory.appendingPathComponent("merge-divergent")
            try divergent.save(root: divergentRoot)
            do {
                _ = try ProLocalState.restore(bytes, current: divergent, root: divergentRoot)
                fatalError("Conflicting report replaced during group import")
            } catch { }
            let convergent = try ProLocalState.load(root: divergentRoot)
            precondition(convergent.archive.drafts == [conflicting] && convergent.preferences == privatePreferences)
            var crossGroup = collection
            crossGroup.sourceReportIDs.append(groupedB.id)
            do {
                _ = try ProPrivateBackup.create(archive: ProArchive(drafts: [crossGroup, groupedA, groupedB]), preferences: ProPreferences(), root: photoRoot, scope: scope)
                fatalError("A private group copy included another client's report")
            } catch { }
            let crossGroupFull = try ProPrivateBackup.create(archive: ProArchive(drafts: [crossGroup, groupedA, groupedB]), preferences: ProPreferences(), root: photoRoot)
            let full = try ProPrivateBackup.read(crossGroupFull)
            precondition(full.version == 1 && full.archive.drafts.map(\.id) == [crossGroup.id, groupedA.id, groupedB.id])
            var broken = collection
            broken.sourceReportIDs.append(UUID())
            do {
                _ = try ProPrivateBackup.create(archive: ProArchive(drafts: [broken, groupedA, groupedB]), preferences: ProPreferences(), root: photoRoot, scope: scope)
                fatalError("Export accepted dangling dependency")
            } catch { }
        }
        precondition(ProMoistureMath.gravimetric(wet: "105,5", dry: "100") == "5.5")
        precondition(ProMoistureMath.gravimetric(wet: "1", dry: "0") == nil)
        precondition(ProMoistureMath.gravimetric(wet: "9", dry: "10") == nil)
        precondition(ProMoistureMath.decimal("1e3") == nil)
        precondition(ProMoistureMath.screedCorrection(temperature: "22") == Decimal(string: "-0.4"))
        precondition(ProMoistureMath.screedCorrection(temperature: "26") == nil)
        var rbk = ["method": "rbkScreed", "unit": "rbkFinal", "sampleTemp": "22", "rbkCalibrated": "80", "rbkTempCorrection": "-0.4", "rbkCapacityCorrection": "0.5", "uncertainty": "2", "instrument": "Vaisala HMP40S (RBK)"]
        precondition(ProMoistureMath.rbkFinal(rbk) == "82")
        rbk["rbkTempCorrection"] = "0"
        precondition(ProMoistureMath.rbkFinal(rbk) == nil)
        let stale = ["method": "gravimetric", "unit": "dryMassPct", "wetMass": "1", "dryMass": "0", "value": "5", "pressure": "4", "reviewed": "yes"]
        let projection = ProMoistureMath.projected(stale)
        precondition(projection["value"] == nil && projection["pressure"] == nil && projection["reviewed"] == nil)
        precondition(ProMoistureMath.visible("wetMass", method: "gravimetric", unit: "dryMassPct"))
        precondition(!ProMoistureMath.visible("wetMass", method: "surface", unit: "index"))
        precondition(ProMoistureDevices.all.count == 17)
        precondition(ProMoistureDevices.units(method: "pin", instrument: "Tramex CME5").isEmpty)
        precondition(ProMoistureDevices.units(method: "surface", instrument: "Gann Hydromette BL Compact B 2") == ["index"])
        let surface = ["method": "surface", "unit": "deviceMass", "instrument": "Tramex CME5", "material": "Concrete", "scale": "device", "value": "6.1", "date": "2026-12-15T12:00"]
        precondition(ProMoistureEvidence.issues(surface).contains("value"))
        var bore = ["method": "borehole", "unit": "rh", "instrument": "Vaisala SHM40 / HMP40S", "material": "Concrete", "value": "80", "date": "2026-12-15T12:00", "prepared": "2026-12-12T12:00", "probeTime": "2026-12-15T11:00", "stabilized": "2026-12-15T11:30"]
        precondition(ProMoistureEvidence.issues(bore).isEmpty)
        bore["stabilized"] = "2026-12-15T11:29"
        precondition(ProMoistureEvidence.issues(bore).contains("stabilized"))
        precondition(ProWaterproofingMath.actualPerArea(area: "10", total: "12") == Decimal(string: "1.2"))
        precondition(ProWaterproofingMath.requiredTotal(area: "10", rate: "1,2") == 12)
        precondition(ProWaterproofingMath.actualPerArea(area: "0", total: "12") == nil)
        precondition(ProDraftMark.labels.count == 25)
        precondition(ProDraftMark.text("ru").contains("ЧЕРНОВИК"))
        precondition(ProDraftMark.text("unknown") == ProDraftMark.text("en"))
        precondition(!ProPDFExchangePolicy.isPDF("DRAFT-TarkastusPro-a.pdf"))
        precondition(!ProPDFExchangePolicy.isPDF("draft-tarkastuspro-b.pdf"))
        var free = ProDraft(kind: .freeform)
        precondition(!ProFinalExport.eligible(free))
        free.site = "Site A"
        free.projectFields = ["Title": "Report", "Content": "Document text"]
        precondition(ProFinalExport.eligible(free))
        precondition(ProFinalExport.name(free) == "Report_Site A")
        do {
            let sorts: [(ProReportKind, String)] = [
                (.waterproofing, "Waterproofing inspection"),
                (.firestop, "Firestop report"),
                (.moisture, "Moisture report"),
                (.freeform, "Custom control")
            ]
            for (kind, title) in sorts {
                var report = ProDraft(kind: kind)
                report.site = "  Unit A / 2  "
                report.projectFields["Title"] = "Custom control"
                precondition(ProFinalExport.name(report) == title + "_Unit A _ 2")
            }
            var emptyObject = ProDraft(kind: .freeform)
            emptyObject.projectFields["Title"] = "  . /  "
            precondition(ProFinalExport.name(emptyObject) == "Report")
            emptyObject.projectFields["Title"] = String(repeating: "ä", count: 160)
            emptyObject.site = String(repeating: "ö", count: 160)
            precondition(ProFinalExport.name(emptyObject).utf8.count == 229)
        }
        precondition(ProPDFContent.field("Notes"," \n ") == nil)
        precondition(ProPDFContent.field("Value","0") == "Value: 0")
        precondition(!ProPDFContent.material(ProMaterialEntry()))
        precondition(ProPDFContent.material(ProMaterialEntry(notes:"Observed")))
        let emptyReading=ProEvidenceEntry(number:1,values:["method":"surface","unit":"index"])
        precondition(!ProPDFContent.evidence(emptyReading,ignoringDefaults:["method":"surface","unit":"index"]))
        var recordedReading=emptyReading; recordedReading.values["value"]="0"
        precondition(ProPDFContent.evidence(recordedReading,ignoringDefaults:["method":"surface","unit":"index"]))
        precondition(ProPDFWords.rows.count == 25 && ProPDFWords.rows.values.allSatisfy{$0.count == 9 && $0.allSatisfy{!$0.isEmpty}})
        precondition(ProPDFWords.text(3,"ru") == "Проверил" && ProPDFWords.text(3,"fi") == "Tarkastanut")
        var technical = ProDraft(kind: .firestop)
        technical.site = free.site
        technical.projectFields = free.projectFields
        precondition(!ProFinalExport.eligible(technical))
        free.sourceReportIDs = [technical.id]
        precondition(!ProFinalExport.eligible(free))
        let exportRoot = directory.appendingPathComponent("export")
        try FileManager.default.createDirectory(at: exportRoot, withIntermediateDirectories: true)
        let legacy = exportRoot.appendingPathComponent("Site A_Report_2026-01-03.pdf")
        let legacyBytes = Data("%PDF-legacy".utf8)
        try legacyBytes.write(to: legacy)
        let first = try ProPDFExchangePolicy.storeSnapshot(Data("%PDF-test-one".utf8), name: "Report_Site A", directory: exportRoot)
        let second = try ProPDFExchangePolicy.storeSnapshot(Data("%PDF-test-two".utf8), name: "Report_Site A", directory: exportRoot)
        precondition(first.lastPathComponent == "Report_Site A.pdf" && second.lastPathComponent == "Report_Site A (2).pdf")
        let bytesFromFirst = try Data(contentsOf: first)
        let bytesFromSecond = try Data(contentsOf: second)
        precondition(bytesFromFirst == Data("%PDF-test-one".utf8))
        precondition(bytesFromSecond == Data("%PDF-test-two".utf8))
        let third = try ProPDFExchangePolicy.storeSnapshot(Data("%PDF-test-three".utf8), name: "Report_Site A", directory: exportRoot)
        precondition(third.lastPathComponent == "Report_Site A (3).pdf")
        let legacyAfter = try Data(contentsOf: legacy)
        precondition(legacyAfter == legacyBytes)
        let originalPDF = try Data(contentsOf: first)
        precondition(originalPDF == Data("%PDF-test-one".utf8))
        var reviewDraft = ProDraft(kind: .firestop)
        reviewDraft.site = "Test site"
        reviewDraft.inspector = "Test inspector"
        reviewDraft.pdfOptions = ProPDFOptions()
        reviewDraft.pdfOptions?.visibleFields = ["email", "firstName", "lastName"]
        reviewDraft.review = try ProReviewPolicy.confirm(reviewDraft, root: evidenceDir)
        precondition(ProReviewPolicy.current(reviewDraft, root: evidenceDir))
        reviewDraft.modifiedAt = Date()
        precondition(ProReviewPolicy.current(reviewDraft, root: evidenceDir))
        let encodedReview = try JSONEncoder().encode(reviewDraft)
        let roundTripReview = try JSONDecoder().decode(ProDraft.self, from: encodedReview)
        precondition(ProReviewPolicy.current(roundTripReview, root: evidenceDir))
        reviewDraft.notes = "Changed evidence"
        precondition(!ProReviewPolicy.current(reviewDraft, root: evidenceDir))
        var evidenceReview = ProDraft(kind: .freeform)
        evidenceReview.site = "Test site"
        evidenceReview.inspector = "Test inspector"
        let reviewFile = try ProAttachmentStore.write(Data([1, 2]), kind: .photo, directory: photoRoot)
        evidenceReview.evidenceFiles = [reviewFile]
        evidenceReview.review = try ProReviewPolicy.confirm(evidenceReview, root: photoRoot)
        precondition(ProReviewPolicy.current(evidenceReview, root: photoRoot))
        try Data([2, 1]).write(to: photoRoot.appendingPathComponent(reviewFile.fileName))
        precondition(!ProReviewPolicy.current(evidenceReview, root: photoRoot))
        var wetRecord = ProDraft(kind: .waterproofing)
        wetRecord.site = "Site A"
        wetRecord.inspector = "Inspector"
        wetRecord.projectFields = ["inspectionDate": "2026-12-15", "inspectionResult": "Observed condition recorded"]
        var wetMaterial = ProMaterialEntry()
        wetMaterial.manufacturer = "Test"
        wetMaterial.product = "Test product"
        wetRecord.materials = [wetMaterial]
        precondition(!ProFinalExport.eligible(wetRecord, root: evidenceDir))
        wetRecord.review = try ProReviewPolicy.confirm(wetRecord, root: evidenceDir)
        precondition(ProFinalExport.eligible(wetRecord, root: evidenceDir))
        wetRecord.notes = "Changed"
        precondition(!ProFinalExport.eligible(wetRecord, root: evidenceDir))
        var signedFree = ProDraft(kind: .freeform)
        signedFree.site = "Site A"
        signedFree.inspector = "Inspector"
        signedFree.projectFields = ["Title": "Report", "Content": "Text"]
        signedFree.evidenceFiles = [signature]
        precondition(!ProFinalExport.eligible(signedFree, root: evidenceDir))
        signedFree.review = try ProReviewPolicy.confirm(signedFree, root: evidenceDir)
        precondition(ProFinalExport.eligible(signedFree, root: evidenceDir))
        signedFree.projectFields["Content"] = "New text"
        precondition(!ProFinalExport.eligible(signedFree, root: evidenceDir))
        var sourceRecord = ProDraft(kind: .freeform)
        sourceRecord.site = "Site A"
        sourceRecord.inspector = "Inspector"
        sourceRecord.projectFields = ["Title": "Document", "Content": "Reviewed source"]
        sourceRecord.review = try ProReviewPolicy.confirm(sourceRecord, root: evidenceDir)
        var collection = ProDraft(kind: .finalReport)
        collection.site = "Site A"
        let combinedTitle = ProL10n.title(.finalReport, language: collection.pdfLanguage)
        precondition(ProFinalExport.name(collection) == combinedTitle + "_Site A")
        collection.inspector = "Inspector"
        collection.sourceReportIDs = [sourceRecord.id]
        collection.collectionSources = try ProCollection.select(collection, sources: [sourceRecord], root: evidenceDir)
        collection.review = try ProReviewPolicy.confirm(collection, root: evidenceDir)
        precondition(ProFinalExport.eligible(collection, sources: [sourceRecord], root: evidenceDir))
        precondition(!ProFinalExport.eligible(collection, sources: [], root: evidenceDir))
        var changedSource = sourceRecord
        changedSource.notes = "Changed source"
        changedSource.review = try ProReviewPolicy.confirm(changedSource, root: evidenceDir)
        precondition(!ProFinalExport.eligible(collection, sources: [changedSource], root: evidenceDir))
        var foreignSource = sourceRecord
        foreignSource.site = "Site B"
        foreignSource.review = try ProReviewPolicy.confirm(foreignSource, root: evidenceDir)
        precondition(!ProFinalExport.eligible(collection, sources: [foreignSource], root: evidenceDir))
        collection.sourceReportIDs.append(sourceRecord.id)
        precondition(!ProFinalExport.eligible(collection, sources: [sourceRecord], root: evidenceDir))
        var familyAnchor = ProMaterialEntry()
        familyAnchor.manufacturer = "Kiilto"
        var nextMaterial = ProMaterialEntry()
        nextMaterial.category = "pohjuste (primer)"
        precondition(ProMaterialFamily.allowed("KIILTO", category: nextMaterial.category, items: [familyAnchor, nextMaterial], excluding: nextMaterial.id))
        precondition(!ProMaterialFamily.allowed("Mapei", category: nextMaterial.category, items: [familyAnchor, nextMaterial], excluding: nextMaterial.id))
        precondition(ProMaterialFamily.allowed("Mapei", category: "tasoite", items: [familyAnchor], excluding: nextMaterial.id))
        precondition(ProMaterialFamily.allowed("Mapei", category: nextMaterial.category, items: [nextMaterial], excluding: nextMaterial.id))
        var searchable = ProDraft(kind: .firestop)
        searchable.site = "Äänekoski"
        searchable.customer = "Заказчик"
        searchable.inspector = "Matti"
        precondition(ProReportSearch.matches("  заказчик AANEKOSKI ", draft: searchable, title: "Firestop"))
        precondition(ProReportSearch.matches("firestop matti", draft: searchable, title: "Firestop"))
        precondition(ProReportSearch.matches("", draft: searchable, title: "Firestop"))
        precondition(!ProReportSearch.matches("unrelated", draft: searchable, title: "Firestop"))
        print("Pro reviewed export, signatures, collection and search tests passed")
    }
}
