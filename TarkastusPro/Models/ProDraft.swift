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
