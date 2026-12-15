import Foundation
enum ProDraftMark {
    static let labels: [String: String] = [
        "en": "DRAFT — NOT AN APPROVED REPORT",
        "fi": "LUONNOS — EI HYVÄKSYTTY RAPORTTI",
        "ru": "ЧЕРНОВИК — ОТЧЁТ НЕ УТВЕРЖДЁН",
        "et": "MUSTAND — KINNITAMATA ARUANNE",
        "sv": "UTKAST — EJ GODKÄND RAPPORT",
        "nb": "UTKAST — IKKE GODKJENT RAPPORT",
        "da": "KLADDE — IKKE GODKENDT RAPPORT",
        "lv": "MELNRAKSTS — NEAPSTIPRINĀTS PĀRSKATS",
        "lt": "JUODRAŠTIS — NEPATVIRTINTA ATASKAITA",
        "de": "ENTWURF — NICHT FREIGEGEBENER BERICHT",
        "fr": "BROUILLON — RAPPORT NON APPROUVÉ",
        "es": "BORRADOR — INFORME NO APROBADO",
        "it": "BOZZA — RAPPORTO NON APPROVATO",
        "pl": "SZKIC — RAPORT NIEZATWIERDZONY",
        "nl": "CONCEPT — NIET GOEDGEKEURD RAPPORT",
        "pt": "RASCUNHO — RELATÓRIO NÃO APROVADO",
        "cs": "KONCEPT — NESCHVÁLENÝ PROTOKOL",
        "sk": "KONCEPT — NESCHVÁLENÝ PROTOKOL",
        "hu": "TERVEZET — NEM JÓVÁHAGYOTT JELENTÉS",
        "ro": "CIORNĂ — RAPORT NEAPROBAT",
        "bg": "ЧЕРНОВА — НЕОДОБРЕН ДОКЛАД",
        "hr": "NACRT — NEODOBRENO IZVJEŠĆE",
        "sl": "OSNUTEK — NEPOTRJENO POROČILO",
        "el": "ΠΡΟΣΧΕΔΙΟ — ΜΗ ΕΓΚΕΚΡΙΜΕΝΗ ΕΚΘΕΣΗ",
        "uk": "ЧЕРНЕТКА — ЗВІТ НЕ ЗАТВЕРДЖЕНО"
    ]
    static func text(_ language: String) -> String { labels[language] ?? labels["en"]! }
}
