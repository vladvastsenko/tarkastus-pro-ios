import SwiftUI

enum ProGroupWords {
    enum Key: Int { case all, grouped, noClient, noSite, scope }
    private static let words: [String: [String]] = [
        "en": ["All", "By client and site", "No client", "No site", "Backup scope"],
        "fi": ["Kaikki", "Asiakkaan ja kohteen mukaan", "Ei asiakasta", "Ei kohdetta", "Varmuuskopion laajuus"],
        "ru": ["Все", "По клиенту и объекту", "Без клиента", "Без объекта", "Что сохранить"],
        "et": ["Kõik", "Kliendi ja objekti järgi", "Kliendita", "Objektita", "Varukoopia ulatus"],
        "sv": ["Alla", "Efter kund och objekt", "Ingen kund", "Inget objekt", "Säkerhetskopians omfattning"],
        "nb": ["Alle", "Etter kunde og objekt", "Ingen kunde", "Intet objekt", "Sikkerhetskopiens omfang"],
        "da": ["Alle", "Efter kunde og objekt", "Ingen kunde", "Intet objekt", "Sikkerhedskopiens omfang"],
        "it": ["Tutti", "Per cliente e sito", "Nessun cliente", "Nessun sito", "Contenuto del backup"],
        "fr": ["Tous", "Par client et site", "Sans client", "Sans site", "Périmètre de la sauvegarde"],
        "es": ["Todos", "Por cliente y obra", "Sin cliente", "Sin obra", "Contenido de la copia"],
        "de": ["Alle", "Nach Kunde und Objekt", "Ohne Kunde", "Ohne Objekt", "Umfang der Sicherung"],
        "pl": ["Wszystkie", "Według klienta i obiektu", "Bez klienta", "Bez obiektu", "Zakres kopii zapasowej"],
        "lt": ["Visi", "Pagal klientą ir objektą", "Be kliento", "Be objekto", "Atsarginės kopijos apimtis"],
        "lv": ["Visi", "Pēc klienta un objekta", "Bez klienta", "Bez objekta", "Dublējuma apjoms"],
        "nl": ["Alle", "Per klant en locatie", "Geen klant", "Geen locatie", "Bereik van back-up"],
        "pt": ["Todos", "Por cliente e local", "Sem cliente", "Sem local", "Âmbito da cópia de segurança"],
        "cs": ["Vše", "Podle klienta a objektu", "Bez klienta", "Bez objektu", "Rozsah zálohy"],
        "sk": ["Všetky", "Podľa klienta a objektu", "Bez klienta", "Bez objektu", "Rozsah zálohy"],
        "hu": ["Összes", "Ügyfél és helyszín szerint", "Nincs ügyfél", "Nincs helyszín", "Biztonsági mentés hatóköre"],
        "ro": ["Toate", "După client și obiectiv", "Fără client", "Fără obiectiv", "Conținutul copiei de rezervă"],
        "bg": ["Всички", "По клиент и обект", "Без клиент", "Без обект", "Обхват на резервното копие"],
        "hr": ["Sve", "Po klijentu i objektu", "Bez klijenta", "Bez objekta", "Opseg sigurnosne kopije"],
        "sl": ["Vse", "Po stranki in objektu", "Brez stranke", "Brez objekta", "Obseg varnostne kopije"],
        "el": ["Όλες", "Ανά πελάτη και έργο", "Χωρίς πελάτη", "Χωρίς έργο", "Περιεχόμενο αντιγράφου"],
        "uk": ["Усі", "За клієнтом і об’єктом", "Без клієнта", "Без об’єкта", "Вміст резервної копії"]
    ]

    static func text(_ key: Key, _ language: String) -> String { (words[language] ?? words["en"]!)[key.rawValue] }
    static func title(_ scope: ProReportGroupScope, _ language: String) -> String {
        switch scope {
        case .all: return text(.all, language)
        case let .client(name): return name ?? text(.noClient, language)
        case let .object(client, site): return (client ?? text(.noClient, language)) + " / " + (site ?? text(.noSite, language))
        }
    }
}

struct ProGroupedReports<Row: View>: View {
    let drafts: [ProDraft]
    let language: String
    @Binding var grouped: Bool
    @State private var expanded = Set<ProReportGroupScope>()
    private let row: (ProDraft) -> Row

    init(drafts: [ProDraft], language: String, grouped: Binding<Bool>, @ViewBuilder row: @escaping (ProDraft) -> Row) {
        self.drafts = drafts
        self.language = language
        _grouped = grouped
        self.row = row
    }

    var body: some View {
        Picker(ProGroupWords.text(.grouped, language), selection: $grouped) {
            Text(ProGroupWords.text(.all, language)).tag(false)
            Text(ProGroupWords.text(.grouped, language)).tag(true)
        }
        .pickerStyle(.segmented)
        .accessibilityIdentifier("report-group-mode")
        if grouped {
            ForEach(ProReportGroups.folders(drafts)) { client in
                DisclosureGroup(client.name ?? ProGroupWords.text(.noClient, language), isExpanded: binding(client.id)) {
                    ForEach(client.objects) { site in
                        DisclosureGroup(site.name ?? ProGroupWords.text(.noSite, language), isExpanded: binding(site.id)) {
                            ForEach(site.drafts, content: row)
                        }
                        .accessibilityIdentifier("report-group-site-" + (site.name ?? ""))
                    }
                }
                .accessibilityIdentifier("report-group-client-" + (client.name ?? ""))
            }
        } else {
            ForEach(drafts, content: row)
        }
    }

    private func binding(_ scope: ProReportGroupScope) -> Binding<Bool> {
        Binding(get: { expanded.contains(scope) }, set: { open in
            if open { expanded.insert(scope) } else { expanded.remove(scope) }
        })
    }
}

struct ProBackupScopePicker: View {
    @Binding var scope: ProReportGroupScope
    let drafts: [ProDraft]
    let language: String

    var body: some View {
        Picker(ProGroupWords.text(.scope, language), selection: $scope) {
            Text(ProGroupWords.text(.all, language)).tag(ProReportGroupScope.all)
            ForEach(ProReportGroups.folders(drafts)) { client in
                Text(ProGroupWords.title(client.id, language)).tag(client.id)
                ForEach(client.objects) { site in
                    Text(ProGroupWords.title(site.id, language)).tag(site.id)
                }
            }
        }.accessibilityIdentifier("backup-scope-picker")
    }
}
