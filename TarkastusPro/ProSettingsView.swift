import SwiftUI

struct ProSettingsView: View {
    @EnvironmentObject private var store: ProStore
    @EnvironmentObject private var premium: ProPremium
    @EnvironmentObject private var network: ProNetwork
    @EnvironmentObject private var ads: ProAds
    @AppStorage("appLanguage") private var language = "en"
    @Environment(\.dismiss) private var dismiss
    @State var preferences: ProPreferences
    var body: some View {
        Form {
            NavigationLink { ProUserGuide(language: language) } label: { Label(ProUserGuide.title(language), systemImage: "book") }
            NavigationLink {
                Form { ProPDFOptionsForm(options: $preferences.pdf) }
                    .navigationTitle("PDF layout")
            } label: { Label(language == "ru" ? "Оформление PDF" : "PDF layout", systemImage: "doc.text") }
                .accessibilityIdentifier("default-pdf-layout")
            Section("Language") { ProLanguageSettingsPicker() }
            Section("Security") { ProBiometricSetting() }
            Section("Subscription") {
                NavigationLink("Premium") { ProPremiumView() }
                if ProAds.allowed(premium, network) && ads.privacyRequired {
                    Button(ProAdsPrivacyWords.label(language)) { Task { await ads.privacyOptions(premium: premium, network: network) } }
                }
            }
            Section("Personal information") {
                TextField("First name", text: $preferences.profile.firstName)
                TextField("Last name", text: $preferences.profile.lastName)
                TextField("Company", text: $preferences.profile.company)
                TextField("Business ID", text: $preferences.profile.businessID)
                TextField("Job title", text: $preferences.profile.role)
                TextField("Phone", text: $preferences.profile.phone).keyboardType(.phonePad)
                TextField("Email", text: $preferences.profile.email).keyboardType(.emailAddress).textInputAutocapitalization(.never)
                TextField("Address", text: $preferences.profile.address)
                TextField("Certificate", text: $preferences.profile.certificate)
            }
            Section("Document appearance") {
                TextField("Header", text: $preferences.profile.header)
                TextField("Footer", text: $preferences.profile.footer)
                Text("Logo")
                ProEvidenceEditor(files: Binding(get: { preferences.profile.logo.map { [$0] } }, set: { preferences.profile.logo = $0?.last }), kinds: [.photo])
                Text("Signature")
                ProEvidenceEditor(files: Binding(get: { preferences.profile.signature.map { [$0] } }, set: { preferences.profile.signature = $0?.last }), kinds: [.signature])
            }
            Section {
                Text("Settings are copied into new reports. Changing your profile does not modify existing reports.").font(.footnote)
                if let website = URL(string: "https://vladi.fi/") {
                    Link(destination: website) {
                        Text(verbatim: "VLADI Mobile Tools & Vision · vladi.fi")
                            .font(.footnote)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .accessibilityIdentifier("vladi-developer-website")
                }
            }
        }
        .navigationTitle("Settings")
        .toolbar { Button("Save") { if store.savePreferences(preferences) { dismiss() } } }
    }
}

struct ProPDFOptionsForm: View {
    @Binding var options: ProPDFOptions
    var body: some View {
        Section("PDF layout") {
            Picker("Paper", selection: $options.paper) { Text("A4").tag("A4"); Text("A3").tag("A3") }
            Picker("Photos per page", selection: $options.photosPerPage) {
                ForEach(ProPDFOptions.photoCounts, id: \.self) { Text(String($0)).tag($0) }
            }
            Picker(ProPDFOptions.qualityTitle(ProL10n.current), selection: Binding(
                get: { options.resolvedPhotoQuality }, set: { options.photoQuality = $0 }
            )) {
                ForEach(ProPDFOptions.qualities, id: \.self) { Text("\($0)%").tag($0) }
            }
            Toggle("Page numbers", isOn: $options.showPageNumbers)
            Toggle("Header", isOn: $options.showHeader)
            Toggle("Footer", isOn: $options.showFooter)
            Toggle("Logo", isOn: $options.showLogo)
            Toggle(ProPlacementWords.text(0), isOn: Binding(get: { options.placements?["signature"] != nil }, set: {
                options.setPlacement($0 ? ProPDFOptions.defaultPlacement("signature") : nil, for: "signature")
            }))
        }
        Section("Personal fields in PDF") {
            ForEach(ProProfile.fields, id: \.self) { key in
                Toggle(ProL10n.text(ProProfile.label(key)), isOn: Binding(get: { options.visibleFields.contains(key) }, set: { enabled in
                    if enabled { options.visibleFields.insert(key) } else { options.visibleFields.remove(key) }
                }))
            }
        }
        Section(ProPlacementWords.text(1)) {
            ForEach(ProPDFOptions.placementFields.filter { key in
                switch key {
                case "header": return options.showHeader
                case "footer": return options.showFooter
                case "logo": return options.showLogo
                case "signature": return options.placements?[key] != nil
                default: return options.visibleFields.contains(key)
                }
            }, id: \.self) { key in
                let title = ProL10n.text(["header":"Header","footer":"Footer","logo":"Logo","signature":"Signature"][key] ?? ProProfile.label(key))
                DisclosureGroup(title) {
                    if key != "signature" {
                        Toggle(ProPlacementWords.text(2), isOn: Binding(get: { options.placements?[key] != nil }, set: {
                            options.setPlacement($0 ? ProPDFOptions.defaultPlacement(key) : nil, for: key)
                        }))
                    }
                    if options.placements?[key] != nil {
                        Toggle(ProPlacementWords.text(3),isOn: placementBinding(key, \.right))
                        Toggle(ProPlacementWords.text(4),isOn: placementBinding(key, \.bottom))
                        Picker(ProPlacementWords.text(5),selection:placementBinding(key, \.pages)) {
                            Text(ProPlacementWords.text(6)).tag(ProPDFPages.all)
                            Text(ProPlacementWords.text(7)).tag(ProPDFPages.first)
                            Text(ProPlacementWords.text(8)).tag(ProPDFPages.last)
                        }
                    }
                }
            }
        }
    }
    private func placementBinding<T>(_ field: String, _ path: WritableKeyPath<ProPDFPlacement,T>) -> Binding<T> {
        Binding(get: { (options.placements?[field] ?? ProPDFOptions.defaultPlacement(field))[keyPath:path] },
                set: { value in
                    var placement = options.placements?[field] ?? ProPDFOptions.defaultPlacement(field)
                    placement[keyPath:path] = value
                    options.setPlacement(placement,for:field)
                })
    }
}

private enum ProPlacementWords {
    static func text(_ index:Int)->String {
        let codes=["en","fi","sv","nb","da","et","lv","lt","ru","de","fr","es","it","pl","nl","pt","cs","sk","hu","ro","bg","hr","sl","el","uk"]
        let rows=[
            ["Place reviewed signature","Field placement","Custom placement","Right","Bottom","Pages","All","First","Last"],
            ["Tarkastetun allekirjoituksen sijainti","Kenttien sijainti","Mukautettu sijainti","Oikealla","Alhaalla","Sivut","Kaikki","Ensimmäinen","Viimeinen"],
            ["Placera granskad signatur","Fältplacering","Anpassad placering","Höger","Nederst","Sidor","Alla","Första","Sista"],
            ["Plasser kontrollert signatur","Feltplassering","Egendefinert plassering","Høyre","Nederst","Sider","Alle","Første","Siste"],
            ["Placér gennemgået underskrift","Feltplacering","Tilpasset placering","Højre","Nederst","Sider","Alle","Første","Sidste"],
            ["Kontrollitud allkirja asukoht","Väljade asukoht","Kohandatud asukoht","Paremal","All","Lehed","Kõik","Esimene","Viimane"],
            ["Pārbaudītā paraksta novietojums","Lauku novietojums","Pielāgots novietojums","Pa labi","Apakšā","Lapas","Visas","Pirmā","Pēdējā"],
            ["Patikrinto parašo vieta","Laukų vieta","Pasirinktinė vieta","Dešinėje","Apačioje","Puslapiai","Visi","Pirmas","Paskutinis"],
            ["Расположение подтверждённой подписи","Расположение реквизитов","Настроить расположение","Справа","Снизу","Страницы","Все","Первая","Последняя"],
            ["Geprüfte Unterschrift platzieren","Feldposition","Eigene Position","Rechts","Unten","Seiten","Alle","Erste","Letzte"],
            ["Placer la signature vérifiée","Position des champs","Position personnalisée","À droite","En bas","Pages","Toutes","Première","Dernière"],
            ["Colocar firma revisada","Posición de campos","Posición personalizada","Derecha","Abajo","Páginas","Todas","Primera","Última"],
            ["Posizione firma verificata","Posizione campi","Posizione personalizzata","Destra","In basso","Pagine","Tutte","Prima","Ultima"],
            ["Położenie sprawdzonego podpisu","Położenie pól","Własne położenie","Prawo","Dół","Strony","Wszystkie","Pierwsza","Ostatnia"],
            ["Plaats gecontroleerde handtekening","Veldpositie","Aangepaste positie","Rechts","Onder","Pagina's","Alle","Eerste","Laatste"],
            ["Posição da assinatura revista","Posição dos campos","Posição personalizada","Direita","Em baixo","Páginas","Todas","Primeira","Última"],
            ["Umístění zkontrolovaného podpisu","Umístění polí","Vlastní umístění","Vpravo","Dole","Stránky","Všechny","První","Poslední"],
            ["Umiestnenie skontrolovaného podpisu","Umiestnenie polí","Vlastné umiestnenie","Vpravo","Dole","Strany","Všetky","Prvá","Posledná"],
            ["Ellenőrzött aláírás helye","Mezők elhelyezése","Egyéni elhelyezés","Jobb","Alul","Oldalak","Mind","Első","Utolsó"],
            ["Poziția semnăturii verificate","Poziția câmpurilor","Poziție personalizată","Dreapta","Jos","Pagini","Toate","Prima","Ultima"],
            ["Позиция на проверения подпис","Позиция на полетата","Персонализирана позиция","Вдясно","Долу","Страници","Всички","Първа","Последна"],
            ["Položaj provjerenog potpisa","Položaj polja","Prilagođeni položaj","Desno","Dolje","Stranice","Sve","Prva","Zadnja"],
            ["Položaj preverjenega podpisa","Položaj polj","Položaj po meri","Desno","Spodaj","Strani","Vse","Prva","Zadnja"],
            ["Θέση ελεγμένης υπογραφής","Θέση πεδίων","Προσαρμοσμένη θέση","Δεξιά","Κάτω","Σελίδες","Όλες","Πρώτη","Τελευταία"],
            ["Розташування перевіреного підпису","Розташування реквізитів","Власне розташування","Праворуч","Знизу","Сторінки","Усі","Перша","Остання"]
        ]
        return rows[codes.firstIndex(of:ProL10n.current) ?? 0][index]
    }
}
