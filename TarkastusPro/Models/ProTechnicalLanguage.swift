import Foundation
enum ProTechnicalLanguage {
    private struct Resource: Decodable { let locales: [String: [String: String]] }
    private static func load(_ kind: String) -> [String: [String: String]] {
        guard let url = Bundle.main.url(forResource: "pro-" + kind, withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let resource = try? JSONDecoder().decode(Resource.self, from: data) else { return [:] }
        return resource.locales
    }
    private static let fire = load("fire")
    private static let moisture = load("moisture")
    static func label(_ key: String, kind: ProReportKind, language: String) -> String {
        switch kind {
        case .firestop: return fire[language]?[key] ?? ProSchema.label(key, kind: kind)
        case .moisture: return moisture[language]?[key] ?? ProSchema.label(key, kind: kind)
        default: return ProL10n.text(ProSchema.label(key, kind: kind), language: language)
        }
    }
}
