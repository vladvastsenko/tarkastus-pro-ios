import Foundation

// Stable identifiers are independent of the display language.
enum ProReportKind: String, Codable, CaseIterable, Identifiable {
    case waterproofing, firestop, moisture, freeform, finalReport
    var id: String { rawValue }
    var title: String {
        switch self {
        case .waterproofing: return "Waterproofing inspection"
        case .firestop: return "Firestop inspection"
        case .moisture: return "Moisture report"
        case .freeform: return "Free-form document"
        case .finalReport: return "Final report"
        }
    }
}

struct ProEvidenceEntry: Codable, Identifiable, Equatable {
    var id = UUID()
    let number: Int
    var values: [String: String] = [:]
    var attachments: [String: [String]] = [:]
    var evidenceFiles: [ProAttachment]? = nil
}

struct ProMeasurementPoint: Codable, Identifiable, Equatable {
    var id = UUID()
    let number: Int
    var values: [String: String] = [:]
    var readings: [ProEvidenceEntry] = []
    var evidenceFiles: [ProAttachment]? = nil
    private(set) var nextReadingNumber = 1

    mutating func removeReading(_ id: UUID) {
        readings.removeAll { $0.id == id }
    }

    mutating func addReading() {
        readings.append(ProEvidenceEntry(number: nextReadingNumber, values: ["method": "surface", "unit": "index"]))
        nextReadingNumber += 1
    }
}

struct ProDraft: Codable, Identifiable, Equatable {
    var id = UUID()
    let kind: ProReportKind
    var createdAt = Date()
    var modifiedAt = Date()
    var customer = ""
    var site = ""
    var inspector = ""
    var notes = ""
    var pdfLanguage = "en"
    var pdfOptions: ProPDFOptions? = nil
    var profileSnapshot: ProProfile? = nil
    var projectFields: [String: String] = [:]
    var materials: [ProMaterialEntry]? = nil
    var fireEntries: [ProEvidenceEntry] = []
    var moisturePoints: [ProMeasurementPoint] = []
    var sourceReportIDs: [UUID] = []
    var collectionSources: [ProCollectionSource]? = nil
    var review: ProReview? = nil
    var planPins: [ProPlanPin]? = nil
    var evidenceFiles: [ProAttachment]? = nil
    private(set) var nextNumber = 1

    mutating func removeFireEntry(_ id: UUID) {
        guard fireEntries.contains(where: { $0.id == id }) else { return }
        fireEntries.removeAll { $0.id == id }
        removePlanPin(target: id)
        review = nil
    }

    mutating func removeMoisturePoint(_ id: UUID) {
        guard moisturePoints.contains(where: { $0.id == id }) else { return }
        moisturePoints.removeAll { $0.id == id }
        removePlanPin(target: id)
        review = nil
    }

    mutating func addFireEntry() {
        guard kind == .firestop else { return }
        fireEntries.append(ProEvidenceEntry(number: nextNumber, values: ["result": "pending"]))
        nextNumber += 1
    }

    mutating func addMoisturePoint() {
        guard kind == .moisture else { return }
        var point = ProMeasurementPoint(number: nextNumber)
        point.addReading()
        moisturePoints.append(point)
        nextNumber += 1
    }
}

enum ProPDFContent {
    static func filled(_ value:String)->Bool { !value.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty }
    static func field(_ label:String,_ value:String)->String? {
        filled(value) ? label+": "+value : nil
    }
    static func material(_ item:ProMaterialEntry)->Bool {
        [item.surface,item.manufacturer,item.product,item.batch,item.notes].contains(where:filled)
    }
    static func evidence(_ item:ProEvidenceEntry, ignoringDefaults:[String:String]=[:])->Bool {
        item.values.contains { key,value in filled(value) && ignoringDefaults[key] != value } ||
        item.attachments.values.contains { $0.contains(where:filled) } || !(item.evidenceFiles ?? []).isEmpty
    }
    static func point(_ item:ProMeasurementPoint)->Bool {
        item.values.values.contains(where:filled) || !(item.evidenceFiles ?? []).isEmpty ||
        item.readings.contains { evidence($0,ignoringDefaults:["method":"surface","unit":"index"]) }
    }
}
