import SwiftUI
import UIKit

enum AppLanguage: String, CaseIterable, Identifiable {
    case en, fi, sv, nb, da, et, lv, lt, ru, de, fr, es, it, pl, nl, pt, cs, sk, hu, ro, bg, hr, sl, el, uk
    var id: String { rawValue }
    var name: String {
        switch self {
        case .en: return "English"
        case .fi: return "Suomi"
        case .sv: return "Svenska"
        case .nb: return "Norsk"
        case .da: return "Dansk"
        case .et: return "Eesti"
        case .lv: return "Latviešu"
        case .lt: return "Lietuvių"
        case .ru: return "Русский"
        case .de: return "Deutsch"
        case .fr: return "Français"
        case .es: return "Español"
        case .it: return "Italiano"
        case .pl: return "Polski"
        case .nl: return "Nederlands"
        case .pt: return "Português"
        case .cs: return "Čeština"
        case .sk: return "Slovenčina"
        case .hu: return "Magyar"
        case .ro: return "Română"
        case .bg: return "Български"
        case .hr: return "Hrvatski"
        case .sl: return "Slovenščina"
        case .el: return "Ελληνικά"
        case .uk: return "Українська"
        }
    }
}
extension AppLanguage {
    var flag: String {
        switch self {
        case .en: return "🇬🇧"
        case .fi: return "🇫🇮"
        case .sv: return "🇸🇪"
        case .nb: return "🇳🇴"
        case .da: return "🇩🇰"
        case .et: return "🇪🇪"
        case .lv: return "🇱🇻"
        case .lt: return "🇱🇹"
        case .ru: return "🇷🇺"
        case .de: return "🇩🇪"
        case .fr: return "🇫🇷"
        case .es: return "🇪🇸"
        case .it: return "🇮🇹"
        case .pl: return "🇵🇱"
        case .nl: return "🇳🇱"
        case .pt: return "🇵🇹"
        case .cs: return "🇨🇿"
        case .sk: return "🇸🇰"
        case .hu: return "🇭🇺"
        case .ro: return "🇷🇴"
        case .bg: return "🇧🇬"
        case .hr: return "🇭🇷"
        case .sl: return "🇸🇮"
        case .el: return "🇬🇷"
        case .uk: return "🇺🇦"
        }
    }
}

enum ProBrand {
    // Android Pro's signed light palette; retain readable adaptive surfaces on iOS.
    static let accent = adaptive(light: 0x17395C, dark: 0xA8C7FE)
    static let ink = adaptive(light: 0x1C302C, dark: 0xECF5F2)
    static let canvas = adaptive(light: 0xFFF6EC, dark: 0x1C1B19)
    static let header = adaptive(light: 0xE3EAF3, dark: 0x26374A)

    private static func adaptive(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            let rgb = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((rgb >> 16) & 255) / 255,
                           green: CGFloat((rgb >> 8) & 255) / 255,
                           blue: CGFloat(rgb & 255) / 255, alpha: 1)
        })
    }
}

struct ProLanguageGate<Content: View>: View {
    @AppStorage("appLanguage") private var language = "en"
    @AppStorage("languageSelected") private var selected = false
    @AppStorage("biometricLock") private var biometricLock = false
    @State private var greeting = UserDefaults.standard.bool(forKey: "languageSelected")
    let personalName: String
    @ViewBuilder var content: () -> Content

    var body: some View {
        Group {
            if !selected {
                ProWelcomeLayout {
                    VStack(spacing: 12) {
                        Text("Choose your language").font(.title2.bold())
                        Picker("Language", selection: $language) {
                            ForEach(AppLanguage.allCases) { item in
                                Text(item.flag + "  " + item.name).tag(item.rawValue)
                            }
                        }.pickerStyle(.menu)
                        Button {
                            greeting = false
                            selected = true
                        } label: {
                            Text("Continue").frame(maxWidth: .infinity).padding(.vertical, 8)
                        }.buttonStyle(.borderedProminent)
                        .accessibilityIdentifier("onboarding-continue")
                    }
                }
            } else if greeting {
                ProWelcomeLayout {
                    Text(greetingText).font(.title2.weight(.semibold))
                        .multilineTextAlignment(.center)
                }
                .task {
                    do {
                        try await Task.sleep(nanoseconds: 2_500_000_000)
                        greeting = false
                    } catch { }
                }
            } else {
                content()
            }
        }
        .environment(\.locale, Locale(identifier: language))
        .tint(ProBrand.accent)
    }

    private var greetingText: String {
        let hour = Calendar.current.component(.hour, from: Date())
        let part = (5...11).contains(hour) ? 0 : (12...17).contains(hour) ? 1 : 2
        let greetings: [String: [String]] = [
            "en": ["Good morning","Good afternoon","Good evening"],
            "fi": ["Huomenta","Hyvää päivää","Hyvää iltaa"],
            "sv": ["God morgon","God dag","God kväll"],
            "nb": ["God morgen","God dag","God kveld"],
            "da": ["Godmorgen","Goddag","Godaften"],
            "et": ["Tere hommikust","Tere päevast","Tere õhtust"],
            "lv": ["Labrīt","Labdien","Labvakar"],
            "lt": ["Labas rytas","Laba diena","Labas vakaras"],
            "fr": ["Bonjour","Bon après-midi","Bonsoir"],
            "es": ["Buenos días","Buenas tardes","Buenas noches"],
            "it": ["Buongiorno","Buon pomeriggio","Buonasera"],
            "pl": ["Dzień dobry","Dzień dobry","Dobry wieczór"],
            "nl": ["Goedemorgen","Goedemiddag","Goedenavond"],
            "pt": ["Bom dia","Boa tarde","Boa noite"],
            "cs": ["Dobré ráno","Dobré odpoledne","Dobrý večer"],
            "sk": ["Dobré ráno","Dobré popoludnie","Dobrý večer"],
            "hu": ["Jó reggelt","Jó napot","Jó estét"],
            "ro": ["Bună dimineața","Bună ziua","Bună seara"],
            "bg": ["Добро утро","Добър ден","Добър вечер"],
            "hr": ["Dobro jutro","Dobar dan","Dobra večer"],
            "sl": ["Dobro jutro","Dober dan","Dober večer"],
            "el": ["Καλημέρα","Καλό απόγευμα","Καλησπέρα"],
            "uk": ["Доброго ранку","Добрий день","Добрий вечір"],
            "de": ["Guten Morgen","Guten Tag","Guten Abend"],
            "ru": ["Доброе утро","Добрый день","Добрый вечер"]
        ]
        let salutation = (greetings[language] ?? greetings["en"]!)[part]
        // Never reveal a personal name before the biometric gate is unlocked.
        let name = biometricLock ? "" : (personalName.split(whereSeparator: { $0.isWhitespace || $0.isNewline }).first.map(String.init) ?? "")
        return name.isEmpty ? salutation : salutation + ", " + name
    }
}

private struct ProWelcomeLayout<Footer: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ViewBuilder var footer: () -> Footer
    var body: some View {
        GeometryReader { geo in
            let horizontal = geo.size.width > geo.size.height && geo.size.width >= 580 && !dynamicTypeSize.isAccessibilitySize
            ScrollView {
                Group {
                    if horizontal {
                        HStack(spacing: 16) {
                            artwork.frame(width: min(geo.size.width * 0.44, 500))
                            footer().frame(maxWidth: 360)
                        }
                    } else {
                        VStack(spacing: 16) {
                            artwork.frame(maxHeight: min(geo.size.height * 0.55, 500))
                            footer().frame(maxWidth: 360)
                        }
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, minHeight: max(0, geo.size.height))
            }
        }
        .foregroundStyle(ProBrand.ink)
        .background(
            LinearGradient(colors: [Color(red: 1, green: 0.88, blue: 0.74),
                                   Color(red: 1, green: 0.96, blue: 0.91),
                                   Color(red: 1, green: 0.92, blue: 0.84)],
                           startPoint: .top, endPoint: .bottom).ignoresSafeArea()
        )
        .environment(\.colorScheme, .light)
    }
    private var artwork: some View {
        Image("ProWelcome").resizable().scaledToFit().accessibilityHidden(true)
    }
}

struct ProLanguageSettingsPicker: View {
    @AppStorage("appLanguage") private var language = "en"
    var body: some View {
        Picker("Language", selection: $language) {
            ForEach(AppLanguage.allCases) { item in Text(item.flag + "  " + item.name).tag(item.rawValue) }
        }
    }
}

