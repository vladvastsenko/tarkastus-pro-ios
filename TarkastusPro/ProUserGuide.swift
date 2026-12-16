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
"ru": ["В настройках укажите язык интерфейса, данные инспектора и компании, подпись, логотип и оформление PDF. Новые отчёты используют текущие настройки.","Выберите контроль гидроизоляции, протокол противопожарных проходок, отчёт измерения влажности или свободную форму. Заполните данные объекта и технические наблюдения, сохраните черновик.","Вводите материалы вручную или используйте каталоги Premium. В категориях системы гидроизоляции выбор из каталога ограничен одним производителем. Фиксируйте фактические нарушения вручную.","Добавьте фотографии, чертежи и номерные отметки. Укажите прибор, метод, единицы и результаты измерений влажности. Проверяйте исходные документы: расчёт сам по себе не означает одобрение.","Подтвердите проверку текущей версии черновика перед окончательным экспортом технического отчёта. Для сводного отчёта выберите проверенные документы одного объекта. Выберите язык PDF и проверьте предварительный просмотр.","Free требует интернет для создания и редактирования отчётов; Premium добавляет работу офлайн, отсутствие рекламы, личные копии и обмен готовыми PDF. Рабочие подписки и доступ к Drive ещё не включены в тестовых сборках.","Регистрация аккаунта в приложении не нужна. Google Drive предназначен для обмена готовыми PDF, а не для редактирования общей базы данных.","Храните личные резервные копии JSON отдельно от общих папок. Копии iOS не импортируют базу Android. Проверяйте настройки конфиденциальности и подписки."],
"sv": ["Välj tätskiktskontroll, brandtätning, fuktmätning eller fri rapport. Ange tekniska uppgifter, mätinstrument, värden, foton och ritningar. Premium-katalogen begränsar tätskiktssystemets val till samma tillverkare; dokumentera verkliga avvikelser manuellt. Granska utkastet före slutlig PDF-export.","Ställ in personuppgifter, logotyp, signatur och PDF-layout. Free kräver internet för redigering; Premium ger offlinearbete, inga annonser, privata säkerhetskopior och delning av färdiga PDF-filer. Produktionstjänster för abonnemang och Drive är ännu inte aktiverade i testversionerna.","Ingen registrering av appkonto. Drive delar färdiga PDF-filer, inte en gemensam databas. Förvara privata JSON-kopior separat; de kan inte importera Android-databaser."],
"nb": ["Velg kontroll av vanntetting, branntetting, fuktmåling eller fritekstrapport. Registrer tekniske data, instrumenter, måleverdier, bilder og tegninger. Premium-katalogen begrenser systemvalg til samme produsent; registrer faktiske avvik manuelt. Kontroller utkastet før endelig PDF-eksport.","Angi personopplysninger, logo, signatur og PDF-oppsett. Free krever nett for redigering; Premium gir frakoblet arbeid, ingen annonser, private sikkerhetskopier og deling av ferdige PDF-er. Produksjonstilgang til abonnement og Drive er ikke aktivert i testversjonene.","Ingen appkontoregistrering. Drive deler ferdige PDF-er, ikke en felles database. Oppbevar private JSON-kopier separat; de importerer ikke Android-databaser."],
"da": ["Vælg vådrumskontrol, brandlukning, fugtmåling eller fri rapport. Registrer tekniske oplysninger, måleudstyr, værdier, fotos og tegninger. Premium-kataloget begrænser valg i vådrumssystemet til samme producent; registrer faktiske afvigelser manuelt. Gennemgå kladden før endelig PDF-eksport.","Indstil personoplysninger, logo, underskrift og PDF-layout. Free kræver internet til redigering; Premium giver offlinearbejde, ingen reklamer, private sikkerhedskopier og deling af færdige PDF'er. Abonnement og Drive er endnu ikke aktiveret til produktionsbrug i testversionerne.","Ingen registrering af appkonto. Drive deler færdige PDF'er, ikke en fælles database. Opbevar private JSON-kopier separat; de importerer ikke Android-databaser."],
"et": ["Vali hüdroisolatsiooni kontroll, tuletõkked, niiskusmõõtmine või vabavormiline aruanne. Sisesta tehnilised andmed, mõõteriistad, näidud, fotod ja joonised. Premiumi kataloog piirab hüdroisolatsioonisüsteemi valiku ühe tootjaga; tegelikud kõrvalekalded sisesta käsitsi. Kontrolli mustandit enne lõpliku PDF-i eksporti.","Seadista isikuandmed, logo, allkiri ja PDF-i paigutus. Free nõuab muutmiseks internetti; Premium võimaldab võrguühenduseta tööd, reklaamivabadust, privaatseid varukoopiaid ja valmis PDF-ide jagamist. Tellimused ja Drive pole testversioonides veel tootmiskasutuseks lubatud.","Rakenduse konto registreerimist ei nõuta. Drive jagab valmis PDF-e, mitte ühist andmebaasi. Hoia privaatseid JSON-varukoopiaid eraldi; need ei impordi Androidi andmebaase."],
"lv": ["Izvēlieties hidroizolācijas pārbaudi, ugunsdrošos blīvējumus, mitruma mērījumus vai brīvas formas pārskatu. Ievadiet tehniskos datus, mērinstrumentus, rādījumus, fotoattēlus un rasējumus. Premium katalogā sistēmas materiālus izvēlas no viena ražotāja; faktiskās neatbilstības ierakstiet manuāli. Pārbaudiet melnrakstu pirms galīgā PDF eksporta.","Iestatiet personas datus, logotipu, parakstu un PDF izkārtojumu. Free rediģēšanai nepieciešams internets; Premium nodrošina darbu bezsaistē, bez reklāmām, privātas rezerves kopijas un gatavu PDF kopīgošanu. Abonementi un Drive testa versijās vēl nav aktivizēti ražošanas lietošanai.","Lietotnes konts nav jāreģistrē. Drive kopīgo gatavus PDF, nevis kopīgu datubāzi. Glabājiet privātās JSON kopijas atsevišķi; tās neimportē Android datubāzes."],
"lt": ["Pasirinkite hidroizoliacijos patikrą, priešgaisrinį sandarinimą, drėgmės matavimą arba laisvos formos ataskaitą. Įrašykite techninius duomenis, prietaisus, matavimus, nuotraukas ir brėžinius. Premium kataloge sistemos medžiagos pasirenkamos iš vieno gamintojo; faktinius neatitikimus įrašykite rankiniu būdu. Patikrinkite juodraštį prieš galutinį PDF eksportą.","Nustatykite asmens duomenis, logotipą, parašą ir PDF išdėstymą. Free redagavimui reikia interneto; Premium leidžia dirbti neprisijungus, be reklamų, kurti privačias kopijas ir dalytis baigtais PDF. Prenumeratos ir Drive dar neįjungti gamybiniam naudojimui bandomosiose versijose.","Programėlės paskyros registruoti nereikia. Drive dalijamasi baigtais PDF, o ne bendra duomenų baze. Privačias JSON kopijas laikykite atskirai; jos neimportuoja Android duomenų bazių."],
"de": ["Abdichtungskontrolle, Brandschottprotokoll, Feuchtemessung oder freien Bericht wählen. Technische Daten, Messgeräte, Messwerte, Fotos und Pläne erfassen. Der Premium-Katalog beschränkt die Systemauswahl auf einen Hersteller; tatsächliche Abweichungen manuell dokumentieren. Entwurf vor dem endgültigen PDF-Export prüfen.","Persönliche Daten, Logo, Unterschrift und PDF-Layout einstellen. Free benötigt Internet zur Bearbeitung; Premium bietet Offline-Arbeit, Werbefreiheit, private Sicherungen und Austausch fertiger PDFs. Abonnements und Drive sind in Testversionen noch nicht für den Produktivbetrieb aktiviert.","Keine Registrierung eines App-Kontos. Drive dient dem Austausch fertiger PDFs, nicht einer gemeinsamen Datenbank. Private JSON-Sicherungen getrennt aufbewahren; sie importieren keine Android-Datenbanken."],
"fr": ["Choisissez le contrôle d’étanchéité, le rapport de calfeutrement coupe-feu, la mesure d’humidité ou le rapport libre. Saisissez données techniques, appareils, mesures, photos et plans. Le catalogue Premium limite les produits du système à un fabricant; consignez les écarts réels manuellement. Vérifiez le brouillon avant l’export PDF final.","Configurez données personnelles, logo, signature et mise en page PDF. Free exige Internet pour modifier; Premium permet le travail hors ligne, sans publicité, les sauvegardes privées et le partage des PDF terminés. Les abonnements et Drive ne sont pas encore activés en production dans les versions de test.","Aucun compte applicatif à créer. Drive partage les PDF terminés, pas une base commune. Conservez les sauvegardes JSON privées séparément; elles n’importent pas les bases Android."],
"es": ["Elija control de impermeabilización, sellado cortafuegos, medición de humedad o informe libre. Registre datos técnicos, instrumentos, lecturas, fotos y planos. El catálogo Premium limita la selección del sistema a un fabricante; documente las desviaciones reales manualmente. Revise el borrador antes de exportar el PDF final.","Configure datos personales, logotipo, firma y diseño PDF. Free requiere Internet para editar; Premium ofrece trabajo sin conexión, sin anuncios, copias privadas y uso compartido de PDF terminados. Las suscripciones y Drive aún no están habilitados para producción en las versiones de prueba.","No se requiere registrar una cuenta de la aplicación. Drive comparte PDF terminados, no una base de datos común. Guarde las copias JSON privadas por separado; no importan bases de datos Android."],
"it": ["Scegli controllo impermeabilizzazione, sigillature antincendio, misurazione dell’umidità o rapporto libero. Registra dati tecnici, strumenti, misure, foto e disegni. Il catalogo Premium limita i prodotti del sistema a un produttore; documenta manualmente le difformità reali. Verifica la bozza prima dell’esportazione PDF finale.","Imposta dati personali, logo, firma e impaginazione PDF. Free richiede Internet per modificare; Premium offre lavoro offline, niente pubblicità, backup privati e condivisione dei PDF completati. Abbonamenti e Drive non sono ancora attivi in produzione nelle versioni di prova.","Non è richiesta la registrazione di un account dell’app. Drive condivide PDF completati, non un database comune. Conserva separatamente i backup JSON privati; non importano database Android."],
"pl": ["Wybierz kontrolę hydroizolacji, uszczelnień przeciwpożarowych, pomiar wilgotności lub raport dowolny. Wprowadź dane techniczne, przyrządy, wyniki, zdjęcia i plany. Katalog Premium ogranicza wybór systemu do jednego producenta; rzeczywiste niezgodności zapisuj ręcznie. Sprawdź wersję roboczą przed końcowym eksportem PDF.","Ustaw dane osobowe, logo, podpis i układ PDF. Free wymaga internetu do edycji; Premium umożliwia pracę offline, brak reklam, prywatne kopie i udostępnianie gotowych PDF. Subskrypcje i Drive nie są jeszcze aktywne produkcyjnie w wersjach testowych.","Nie trzeba rejestrować konta aplikacji. Drive udostępnia gotowe PDF, nie wspólną bazę danych. Przechowuj prywatne kopie JSON oddzielnie; nie importują baz Android."],
"nl": ["Kies controle van waterdichting, brandwerende afdichting, vochtmeting of een vrij rapport. Registreer technische gegevens, meetinstrumenten, waarden, foto's en tekeningen. De Premium-catalogus beperkt systeemkeuzes tot één fabrikant; leg werkelijke afwijkingen handmatig vast. Controleer het concept vóór de definitieve PDF-export.","Stel persoonsgegevens, logo, handtekening en PDF-opmaak in. Free vereist internet voor bewerken; Premium biedt offline werken, geen advertenties, privéback-ups en delen van voltooide PDF's. Abonnementen en Drive zijn nog niet voor productie geactiveerd in testversies.","Geen registratie van een app-account. Drive deelt voltooide PDF's, geen gedeelde database. Bewaar privé-JSON-back-ups apart; ze importeren geen Android-databases."],
"pt": ["Escolha controlo de impermeabilização, selagem corta-fogo, medição de humidade ou relatório livre. Registe dados técnicos, instrumentos, medições, fotografias e plantas. O catálogo Premium limita a escolha do sistema a um fabricante; registe manualmente os desvios reais. Reveja o rascunho antes da exportação final em PDF.","Configure dados pessoais, logótipo, assinatura e layout PDF. Free exige Internet para edição; Premium permite trabalhar offline, sem anúncios, criar cópias privadas e partilhar PDF concluídos. As subscrições e o Drive ainda não estão ativos em produção nas versões de teste.","Não é necessário registar uma conta da aplicação. O Drive partilha PDF concluídos, não uma base de dados comum. Guarde as cópias JSON privadas separadamente; não importam bases Android."],
"cs": ["Vyberte kontrolu hydroizolace, požárních ucpávek, měření vlhkosti nebo volnou zprávu. Zadejte technické údaje, měřidla, výsledky, fotografie a výkresy. Katalog Premium omezuje systémové materiály na jednoho výrobce; skutečné odchylky zaznamenejte ručně. Zkontrolujte koncept před finálním exportem PDF.","Nastavte osobní údaje, logo, podpis a rozvržení PDF. Free vyžaduje internet pro úpravy; Premium umožňuje práci offline, bez reklam, soukromé zálohy a sdílení hotových PDF. Předplatné a Drive zatím nejsou v testovacích verzích aktivní pro produkci.","Registrace účtu aplikace není nutná. Drive sdílí hotová PDF, nikoli společnou databázi. Soukromé zálohy JSON ukládejte odděleně; neimportují databáze Android."],
"sk": ["Vyberte kontrolu hydroizolácie, protipožiarnych upchávok, meranie vlhkosti alebo voľnú správu. Zadajte technické údaje, meradlá, výsledky, fotografie a výkresy. Katalóg Premium obmedzuje systémové materiály na jedného výrobcu; skutočné odchýlky zapíšte ručne. Skontrolujte koncept pred konečným exportom PDF.","Nastavte osobné údaje, logo, podpis a rozloženie PDF. Free vyžaduje internet na úpravy; Premium umožňuje prácu offline, bez reklám, súkromné zálohy a zdieľanie hotových PDF. Predplatné a Drive ešte nie sú v testovacích verziách aktívne pre produkciu.","Registrácia účtu aplikácie nie je potrebná. Drive zdieľa hotové PDF, nie spoločnú databázu. Súkromné JSON zálohy ukladajte oddelene; neimportujú databázy Android."],
"hu": ["Válasszon vízszigetelési ellenőrzést, tűzgátló tömítést, nedvességmérést vagy szabad jelentést. Rögzítse a műszaki adatokat, műszereket, méréseket, fényképeket és terveket. A Premium katalógus egy gyártóra korlátozza a rendszeranyagok kiválasztását; a tényleges eltéréseket kézzel dokumentálja. A végleges PDF-export előtt ellenőrizze a piszkozatot.","Állítsa be a személyes adatokat, logót, aláírást és PDF-elrendezést. A Free szerkesztéshez internetet igényel; a Premium offline munkát, reklámmentességet, privát mentéseket és kész PDF-ek megosztását biztosítja. Az előfizetések és a Drive éles használata még nem aktív a tesztverziókban.","Nem szükséges alkalmazásfiókot regisztrálni. A Drive kész PDF-eket oszt meg, nem közös adatbázist. A privát JSON-mentéseket külön tárolja; nem importálnak Android-adatbázist."],
"ro": ["Alegeți controlul hidroizolației, etanșarea antifoc, măsurarea umidității sau raportul liber. Introduceți date tehnice, instrumente, măsurători, fotografii și planuri. Catalogul Premium limitează materialele sistemului la un producător; documentați manual abaterile reale. Verificați ciorna înaintea exportului PDF final.","Configurați datele personale, sigla, semnătura și aspectul PDF. Free necesită internet pentru editare; Premium oferă lucru offline, fără reclame, copii private și partajarea PDF-urilor finalizate. Abonamentele și Drive nu sunt încă activate pentru producție în versiunile de test.","Nu este necesar un cont al aplicației. Drive partajează PDF-uri finalizate, nu o bază comună. Păstrați separat copiile JSON private; acestea nu importă baze Android."],
"bg": ["Изберете контрол на хидроизолация, противопожарни уплътнения, измерване на влага или свободен отчет. Въведете технически данни, уреди, измервания, снимки и чертежи. Каталогът Premium ограничава системните материали до един производител; действителните отклонения документирайте ръчно. Проверете черновата преди окончателния PDF.","Настройте лични данни, лого, подпис и оформление на PDF. Free изисква интернет за редактиране; Premium предлага офлайн работа, без реклами, лични копия и споделяне на готови PDF. Абонаментите и Drive все още не са активирани за производствена употреба в тестовите версии.","Не се изисква регистрация на акаунт. Drive споделя готови PDF, не обща база. Съхранявайте личните JSON копия отделно; те не импортират Android бази."],
"hr": ["Odaberite kontrolu hidroizolacije, protupožarno brtvljenje, mjerenje vlage ili slobodno izvješće. Unesite tehničke podatke, instrumente, mjerenja, fotografije i nacrte. Premium katalog ograničava odabir sustava na jednog proizvođača; stvarna odstupanja zabilježite ručno. Provjerite nacrt prije konačnog PDF izvoza.","Postavite osobne podatke, logotip, potpis i izgled PDF-a. Free zahtijeva internet za uređivanje; Premium omogućuje rad izvan mreže, bez oglasa, privatne kopije i dijeljenje gotovih PDF-ova. Pretplate i Drive još nisu aktivirani za produkciju u testnim verzijama.","Registracija računa aplikacije nije potrebna. Drive dijeli gotove PDF-ove, ne zajedničku bazu. Privatne JSON kopije čuvajte odvojeno; ne uvoze Android baze."],
"sl": ["Izberite nadzor hidroizolacije, požarnih tesnitev, merjenje vlage ali prosto poročilo. Vnesite tehnične podatke, merilnike, meritve, fotografije in načrte. Katalog Premium omejuje izbor sistema na enega proizvajalca; dejanska odstopanja zapišite ročno. Preverite osnutek pred končnim izvozom PDF.","Nastavite osebne podatke, logotip, podpis in postavitev PDF. Free za urejanje potrebuje internet; Premium omogoča delo brez povezave, brez oglasov, zasebne kopije in deljenje končanih PDF. Naročnine in Drive še niso aktivirani za produkcijo v testnih različicah.","Registracija računa aplikacije ni potrebna. Drive deli končane PDF, ne skupne baze. Zasebne JSON kopije hranite ločeno; ne uvažajo baz Android."],
"el": ["Επιλέξτε έλεγχο στεγανοποίησης, πυροφραγών, μέτρηση υγρασίας ή ελεύθερη αναφορά. Καταγράψτε τεχνικά στοιχεία, όργανα, μετρήσεις, φωτογραφίες και σχέδια. Ο κατάλογος Premium περιορίζει την επιλογή συστήματος σε έναν κατασκευαστή· καταγράψτε χειροκίνητα τις πραγματικές αποκλίσεις. Ελέγξτε το πρόχειρο πριν την τελική εξαγωγή PDF.","Ρυθμίστε προσωπικά στοιχεία, λογότυπο, υπογραφή και διάταξη PDF. Το Free απαιτεί διαδίκτυο για επεξεργασία· το Premium προσφέρει εργασία εκτός σύνδεσης, χωρίς διαφημίσεις, ιδιωτικά αντίγραφα και κοινή χρήση ολοκληρωμένων PDF. Συνδρομές και Drive δεν έχουν ενεργοποιηθεί ακόμη για παραγωγική χρήση στις δοκιμαστικές εκδόσεις.","Δεν απαιτείται εγγραφή λογαριασμού εφαρμογής. Το Drive μοιράζεται ολοκληρωμένα PDF, όχι κοινή βάση δεδομένων. Φυλάξτε χωριστά τα ιδιωτικά αντίγραφα JSON· δεν εισάγουν βάσεις Android."],
"uk": ["Виберіть контроль гідроізоляції, протипожежних проходок, вимірювання вологості або довільний звіт. Запишіть технічні дані, прилади, вимірювання, фотографії та креслення. Каталог Premium обмежує вибір матеріалів системи одним виробником; фактичні відхилення фіксуйте вручну. Перевірте чернетку перед остаточним експортом PDF.","Налаштуйте особисті дані, логотип, підпис і оформлення PDF. Free потребує інтернету для редагування; Premium додає офлайн-роботу, відсутність реклами, приватні копії та обмін готовими PDF. Підписки й Drive ще не активовані для робочого використання в тестових версіях.","Реєстрація облікового запису застосунку не потрібна. Drive обмінюється готовими PDF, а не спільною базою. Зберігайте приватні JSON-копії окремо; вони не імпортують бази Android."]]
    private static let names: [String:String] = ["en": "English",
"fi": "Suomi",
"ru": "Русский",
"sv": "Svenska",
"nb": "Norsk",
"da": "Dansk",
"et": "Eesti",
"lv": "Latviešu",
"lt": "Lietuvių",
"de": "Deutsch",
"fr": "Français",
"es": "Español",
"it": "Italiano",
"pl": "Polski",
"nl": "Nederlands",
"pt": "Português",
"cs": "Čeština",
"sk": "Slovenčina",
"hu": "Magyar",
"ro": "Română",
"bg": "Български",
"hr": "Hrvatski",
"sl": "Slovenščina",
"el": "Ελληνικά",
"uk": "Українська"]
    private static let pickerLabels: [String:String] = ["en": "Language",
"fi": "Kieli",
"ru": "Язык",
"sv": "Språk",
"nb": "Språk",
"da": "Sprog",
"et": "Keel",
"lv": "Valoda",
"lt": "Kalba",
"de": "Sprache",
"fr": "Langue",
"es": "Idioma",
"it": "Lingua",
"pl": "Język",
"nl": "Taal",
"pt": "Idioma",
"cs": "Jazyk",
"sk": "Jazyk",
"hu": "Nyelv",
"ro": "Limbă",
"bg": "Език",
"hr": "Jezik",
"sl": "Jezik",
"el": "Γλώσσα",
"uk": "Мова"]
    private var code:String {Self.instructions[selected] != nil ? selected : Self.instructions[language] != nil ? language : "en"}
    var body:some View {
        List {
            Section {
                Picker(Self.pickerLabels[code] ?? "Language",selection:Binding(get:{code},set:{selected=$0})) {
                    ForEach(Self.names.keys.sorted(),id:\.self) {Text(Self.names[$0] ?? $0).tag($0)}
                }
            }
            Section {
                ForEach(Array((Self.instructions[code] ?? []).enumerated()),id:\.offset) { index, paragraph in
                    HStack(alignment:.top,spacing:10) {
                        Text(String(index+1)+".").font(.headline).foregroundStyle(.secondary)
                        Text(verbatim: paragraph).fixedSize(horizontal:false,vertical:true)
                    }.padding(.vertical,4)
                }
            }
        }.navigationTitle(Self.title(language))
    }
}
