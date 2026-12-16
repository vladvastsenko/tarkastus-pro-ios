import SwiftUI

// Offline iOS-specific quick start; do not reuse Android-only workflows.
struct ProUserGuide: View {
    let language: String
    @State private var selected = ""
    static let titles: [String:String] = ["en": "User guide",
"fi": "Käyttöohje",
"ru": "Руководство пользователя",
"sv": "Användarhandbok",
"nb": "Brukerveiledning",
"da": "Brugervejledning",
"et": "Kasutusjuhend",
"lv": "Lietotāja rokasgrāmata",
"lt": "Naudotojo vadovas",
"de": "Benutzerhandbuch",
"fr": "Guide utilisateur",
"es": "Guía de usuario",
"it": "Guida utente",
"pl": "Instrukcja obsługi",
"nl": "Gebruikershandleiding",
"pt": "Manual do utilizador",
"cs": "Uživatelská příručka",
"sk": "Používateľská príručka",
"hu": "Felhasználói útmutató",
"ro": "Ghid de utilizare",
"bg": "Ръководство за потребителя",
"hr": "Korisnički priručnik",
"sl": "Uporabniški priročnik",
"el": "Οδηγός χρήστη",
"uk": "Посібник користувача",
"is": "Notendahandbók"]
    static func title(_ language:String)->String {titles[language] ?? titles["en"]!}
    private static let instructions: [String:[String]] = ["en": ["Set the interface language, inspector and company details, signature, logo and PDF layout in Settings. New reports use the current profile.","Choose waterproofing inspection, firestop record, moisture measurement or free-form report. Fill in the project and technical observations, then save the draft.","Enter materials manually or use the Premium catalogues. Waterproofing system catalogue selections are restricted to one manufacturer across system categories. Record actual findings even if materials do not match.","Add evidence photographs, plans and numbered marks. Record moisture instrument, method, unit and readings. Check the source evidence rather than treating calculations as approval.","Confirm the review of the current draft before final technical export. Select reviewed documents of the same site for a final collection. Choose PDF language and preview before sharing.","Free needs internet for editing and creating reports; Premium adds offline work, no ads, private backups and shared finished PDFs. Subscription and Drive production access are not yet enabled in these test builds.","No app account registration is required. Google Drive is for shared finished PDFs, not for editing a shared database.","Keep private JSON backups outside shared folders. iOS backups are not Android database imports. Check the app’s privacy and subscription settings."],
"fi": ["Määritä asetuksissa käyttöliittymän kieli, tarkastajan ja yrityksen tiedot, allekirjoitus, logo ja PDF-asettelu. Uudet raportit käyttävät nykyisiä tietoja.","Valitse vedeneristyksen valvontapöytäkirja, palokatkopöytäkirja, kosteusraportti tai vapaamuotoinen raportti. Täytä kohteen tiedot ja tekniset havainnot sekä tallenna luonnos.","Kirjaa materiaalit käsin tai käytä Premium-tuoteluetteloita. Vedeneristysjärjestelmän luettelovalinnat rajoitetaan saman valmistajan tuotteisiin järjestelmän tuoteryhmissä. Kirjaa todelliset havainnot myös poikkeamista.","Lisää todentavat valokuvat, piirustukset ja numeroidut merkinnät. Kirjaa kosteusmittarin tiedot, menetelmä, yksikkö ja lukemat. Tarkista lähdeaineisto; laskelma ei ole hyväksyntä.","Vahvista ajantasaisen luonnoksen tarkastus ennen teknisen loppuraportin vientiä. Valitse saman kohteen tarkastetut asiakirjat koontiin. Valitse PDF:n kieli ja esikatsele ennen jakamista.","Free vaatii internetyhteyden muokkaukseen ja raporttien luontiin; Premium mahdollistaa offline-työn, mainoksettomuuden, yksityiset varmuuskopiot ja valmiiden PDF-tiedostojen jakamisen. Tilauksen ja Driven tuotantokäyttö ei ole vielä käytössä näissä testiversioissa.","Sovellukseen ei rekisteröidä tiliä. Google Drive on valmiiden PDF-tiedostojen jakamiseen, ei yhteisen tietokannan muokkaamiseen.","Säilytä yksityiset JSON-varmuuskopiot erillään jaetuista kansioista. iOS-varmuuskopiot eivät ole Android-tietokantatuonteja. Tarkista tietosuoja- ja tilausasetukset."],
"ru": ["В настройках укажите язык интерфейса, данные инспектора и компании, подпись, логотип и оформление PDF. Новые отчёты используют текущие настройки.","Выберите контроль гидроизоляции, протокол противопожарных проходок, отчёт измерения влажности или свободную форму. Заполните данные объекта и технические наблюдения, сохраните черновик.","Вводите материалы вручную или используйте каталоги Premium. В категориях системы гидроизоляции выбор из каталога ограничен одним производителем. Фиксируйте фактические нарушения вручную.","Добавьте фотографии, чертежи и номерные отметки. Укажите прибор, метод, единицы и результаты измерений влажности. Проверяйте исходные документы: расчёт сам по себе не означает одобрение.","Подтвердите проверку текущей версии черновика перед окончательным экспортом технического отчёта. Для сводного отчёта выберите проверенные документы одного объекта. Выберите язык PDF и проверьте предварительный просмотр.","Free требует интернет для создания и редактирования отчётов; Premium добавляет работу офлайн, отсутствие рекламы, личные копии и обмен готовыми PDF. Рабочие подписки и доступ к Drive ещё не включены в тестовых сборках.","Регистрация аккаунта в приложении не нужна. Google Drive предназначен для обмена готовыми PDF, а не для редактирования общей базы данных.","Храните личные резервные копии JSON отдельно от общих папок. Копии iOS не импортируют базу Android. Проверяйте настройки конфиденциальности и подписки."]]
    private static let names: [String:String] = ["en": "English",
"fi": "Suomi",
"ru": "Русский"]
    private var code:String {Self.instructions[selected] != nil ? selected : Self.instructions[language] != nil ? language : "en"}
    var body:some View {
        List {
            Section {
                Picker("Language",selection:Binding(get:{code},set:{selected=$0})) {
                    ForEach(Self.names.keys.sorted(),id:\.self) {Text(Self.names[$0] ?? $0).tag($0)}
                }
                if Self.instructions[language] == nil {Text("This iOS guide is currently available in "+Self.names.keys.sorted().compactMap{Self.names[$0]}.joined(separator:", ")+".").font(.caption).foregroundStyle(.secondary)}
            }
            Section("Tarkastus Pro · iOS") {
                ForEach(Array((Self.instructions[code] ?? []).enumerated()),id:\.offset) { index, paragraph in
                    HStack(alignment:.top,spacing:10) {
                        Text(String(index+1)+".").font(.headline).foregroundStyle(.secondary)
                        Text(paragraph).fixedSize(horizontal:false,vertical:true)
                    }.padding(.vertical,4)
                }
            }
        }.navigationTitle(Self.title(language))
    }
}
