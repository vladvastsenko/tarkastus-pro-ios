import Foundation
enum ProL10n {
    static var current: String { UserDefaults.standard.string(forKey: "appLanguage") ?? "en" }
    static func text(_ key: String, language: String = current) -> String {
        guard let path = Bundle.main.path(forResource: language, ofType: "lproj"), let bundle = Bundle(path: path) else { return key }
        return bundle.localizedString(forKey: key, value: key, table: nil)
    }
    static func title(_ kind: ProReportKind, language: String = current) -> String {
        text(kind.title, language: language)
    }
    static func category(_ key: String, language: String = current) -> String {
        guard ProCatalog.categories.contains(where: { $0.0 == key }) else { return key }
        let source = key.prefix(1).uppercased() + key.dropFirst()
        return text(source, language: language)
    }
}
