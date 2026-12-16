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
            ProPDFOptionsForm(options: $preferences.pdf)
            Section {
                Text("Settings are copied into new reports. Changing your profile does not modify existing reports.").font(.footnote)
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
            Toggle("Profile signature", isOn: $options.showSignature)
        }
        Section("Personal fields in PDF") {
            ForEach(ProProfile.fields, id: \.self) { key in
                Toggle(ProL10n.text(ProProfile.label(key)), isOn: Binding(get: { options.visibleFields.contains(key) }, set: { enabled in
                    if enabled { options.visibleFields.insert(key) } else { options.visibleFields.remove(key) }
                }))
            }
        }
    }
}
