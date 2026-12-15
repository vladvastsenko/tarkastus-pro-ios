import Foundation

// Preliminary checks copied from Android fireEvidenceIssues. They do not prove
// fire resistance, and the development editor cannot mark a system accepted.
enum ProFireEvidence {
    static func issues(_ entry: ProEvidenceEntry, site: String, inspector: String) -> [String] {
        func blank(_ s: String) -> Bool { s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        func value(_ k: String) -> String { entry.values[k] ?? "" }
        var result: [String] = []
        if blank(site) { result.append("site") }
        if blank(inspector) && blank(value("inspector")) { result.append("inspector") }
        for key in ["location", "detail", "construction", "service", "manufacturer", "product", "eta", "etaDetail", "requiredEi", "documentedEi"] where blank(value(key)) {
            result.append(key)
        }
        if let required = eiMinutes(value("requiredEi")), let documented = eiMinutes(value("documentedEi")), documented < required {
            result.append("eiBelow")
        }
        if let eta = capture(value("eta"), pattern: #"^(?:ETA[ -]*)?(\d{2})\s*[/ -]\s*(\d{4})$"#), eta.count == 2,
           ["13/0335", "10/0389", "24/0967"].contains(eta.joined(separator: "/")) {
            result.append("linearEta")
        }
        return result
    }
    private static func eiMinutes(_ value: String) -> Int? {
        capture(value, pattern: #"^EI\s*(\d{1,3})(?:\s*[-–]?\s*[UC]/[UC])?$"#)?.first.flatMap(Int.init)
    }
    private static func capture(_ value: String, pattern: String) -> [String]? {
        let text = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) else { return nil }
        return (1..<match.numberOfRanges).compactMap { i in Range(match.range(at: i), in: text).map { String(text[$0]) } }
    }
    static func updateProduct(_ entry: inout ProEvidenceEntry, key: String, value: String) {
        guard ["manufacturer", "product"].contains(key), entry.values[key] != value else { return }
        entry.values[key] = value
        let obsolete = (key == "manufacturer" ? ["product"] : []) +
            ["eta", "etaDetail", "dop", "revision", "documentedEi", "rating", "batch"]
        for field in obsolete { entry.values.removeValue(forKey: field) }
        entry.values["result"] = "pending"
    }
}
