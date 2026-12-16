import Foundation

struct ProMaterialEntry: Codable, Equatable, Identifiable {
    var id = UUID()
    var category = "vedeneriste"
    var surface = ""
    var manufacturer = ""
    var product = ""
    var batch = ""
    var notes = ""
}

// Snapshot of Android Pro's Finnish catalogue. No product listing constitutes
// a suitability assessment or a current manufacturer instruction.
enum ProCatalog {
    struct Product {
        let category: String
        let manufacturer: String
        let name: String
    }
    static let categories: [(String, String)] = [
        ("tasoite", "Levelling compound"), ("pohjuste (primer)", "Primer"),
        ("vedeneriste", "Waterproofing"), ("kaivotyyppi", "Drain type"),
        ("kaivolaippa / lattiakaivovahvike", "Drain flange / reinforcement"),
        ("nurkkavahvike / vahvikenauha", "Corner reinforcement / tape"),
        ("läpivientivahvike", "Penetration reinforcement"),
        ("läpivientien tiivistysmassa", "Penetration sealant"),
        ("kiinnityslaasti", "Tile adhesive"), ("laatat", "Tiles"),
        ("seinäsaumaus", "Wall grout"), ("lattiasaumaus", "Floor grout"),
        ("elastinen saumausmassa", "Elastic sealant")
    ]
    static let wetProducts: [Product] = [
        Product(category: "tasoite", manufacturer: "Kiilto", name: "SR DF Pikamärkätilatasoite"),
        Product(category: "tasoite", manufacturer: "Kiilto", name: "SK Märkätilatasoite"),
        Product(category: "tasoite", manufacturer: "Kiilto", name: "TM DF Seinän pikatäyttömassa"),
        Product(category: "tasoite", manufacturer: "Kiilto", name: "OT Light Kevyttäytteinen seinän oikaisutasoite"),
        Product(category: "tasoite", manufacturer: "Kiilto", name: "OT Seinän oikaisutasoite"),
        Product(category: "tasoite", manufacturer: "Kiilto", name: "TT Seinätasoite"),
        Product(category: "tasoite", manufacturer: "Kiilto", name: "60 Pikalattiamassa"),
        Product(category: "tasoite", manufacturer: "Kiilto", name: "70 Lattiamassa"),
        Product(category: "tasoite", manufacturer: "Kiilto", name: "80 Oikaisutasoite"),
        Product(category: "tasoite", manufacturer: "Kiilto", name: "Floor Heat DF Lattialämmitystasoite"),
        Product(category: "tasoite", manufacturer: "Kiilto", name: "TopPlan DF Lattiatasoite"),
        Product(category: "tasoite", manufacturer: "Kiilto", name: "Maxirapid Erikoisnopea tasoite"),
        Product(category: "tasoite", manufacturer: "Kiilto", name: "Pro Easyrapid Erikoisnopea hienotasoite"),
        Product(category: "pohjuste (primer)", manufacturer: "Kiilto", name: "PrimerOne"),
        Product(category: "pohjuste (primer)", manufacturer: "Kiilto", name: "Pro Keraprimer"),
        Product(category: "vedeneriste", manufacturer: "Kiilto", name: "Kerafiber"),
        Product(category: "vedeneriste", manufacturer: "Kiilto", name: "KeraPro"),
        Product(category: "vedeneriste", manufacturer: "Kiilto", name: "Keramix"),
        Product(category: "vedeneriste", manufacturer: "Kiilto", name: "KeraSafe+"),
        Product(category: "vedeneriste", manufacturer: "Kiilto", name: "Pro KeraSafe Project"),
        Product(category: "kaivolaippa / lattiakaivovahvike", manufacturer: "Kiilto", name: "Easy Kaivolaippa"),
        Product(category: "kaivolaippa / lattiakaivovahvike", manufacturer: "Kiilto", name: "KeraSafe Kaivolaippa"),
        Product(category: "kaivolaippa / lattiakaivovahvike", manufacturer: "Kiilto", name: "Lattiakaivovahvike"),
        Product(category: "nurkkavahvike / vahvikenauha", manufacturer: "Kiilto", name: "Nurkkavahvikenauha"),
        Product(category: "läpivientivahvike", manufacturer: "Kiilto", name: "Läpivientivahvike"),
        Product(category: "läpivientien tiivistysmassa", manufacturer: "Kiilto", name: "Pro XPU"),
        Product(category: "kiinnityslaasti", manufacturer: "Kiilto", name: "Highflex S2 DF"),
        Product(category: "kiinnityslaasti", manufacturer: "Kiilto", name: "Superfix DF"),
        Product(category: "kiinnityslaasti", manufacturer: "Kiilto", name: "Pro Lightfix"),
        Product(category: "kiinnityslaasti", manufacturer: "Kiilto", name: "Flexfix"),
        Product(category: "kiinnityslaasti", manufacturer: "Kiilto", name: "Kerapid DF"),
        Product(category: "kiinnityslaasti", manufacturer: "Kiilto", name: "Pro XL Fix S2"),
        Product(category: "kiinnityslaasti", manufacturer: "Kiilto", name: "Floorfix DF Rapid"),
        Product(category: "kiinnityslaasti", manufacturer: "Kiilto", name: "Floorfix DF"),
        Product(category: "seinäsaumaus", manufacturer: "Kiilto", name: "Pro Tile Grout"),
        Product(category: "seinäsaumaus", manufacturer: "Kiilto", name: "Pro Epoxy Tile Grout"),
        Product(category: "lattiasaumaus", manufacturer: "Kiilto", name: "Pro Floor Tile Grout"),
        Product(category: "lattiasaumaus", manufacturer: "Kiilto", name: "Pro Epoxy Tile Grout"),
        Product(category: "elastinen saumausmassa", manufacturer: "Kiilto", name: "Pro Sanitary Silicone"),
        Product(category: "elastinen saumausmassa", manufacturer: "Kiilto", name: "Pro Silicone E"),
        Product(category: "tasoite", manufacturer: "weber", name: "MT Märkätilatasoite"),
        Product(category: "tasoite", manufacturer: "weber", name: "TT+ Täyttötasoite"),
        Product(category: "tasoite", manufacturer: "weber", name: "MTL Märkätilalaasti"),
        Product(category: "tasoite", manufacturer: "weber", name: "PTM Pikatäyttömassa"),
        Product(category: "tasoite", manufacturer: "weber", name: "6000 Pikamassa"),
        Product(category: "tasoite", manufacturer: "weber", name: "3100 Hienotasoite"),
        Product(category: "tasoite", manufacturer: "weber", name: "5000 Lattiamassa"),
        Product(category: "tasoite", manufacturer: "weber", name: "5400 Lämpölattiamassa"),
        Product(category: "pohjuste (primer)", manufacturer: "weber", name: "MD 16 Dispersio"),
        Product(category: "pohjuste (primer)", manufacturer: "weber", name: "MS+/MB Kosteussulku"),
        Product(category: "vedeneriste", manufacturer: "weber", name: "WP+ Vedeneristysmassa"),
        Product(category: "vedeneriste", manufacturer: "weber", name: "Superflex D2 Eristyslaasti"),
        Product(category: "kaivolaippa / lattiakaivovahvike", manufacturer: "weber", name: "webertec DC Kaivolaippa"),
        Product(category: "nurkkavahvike / vahvikenauha", manufacturer: "weber", name: "webertec sealstrip 120 mm Nauha"),
        Product(category: "nurkkavahvike / vahvikenauha", manufacturer: "weber", name: "IC Sisäkulma"),
        Product(category: "nurkkavahvike / vahvikenauha", manufacturer: "weber", name: "OC Ulkokulmakappale"),
        Product(category: "nurkkavahvike / vahvikenauha", manufacturer: "weber", name: "FC Kuitukangasnauha"),
        Product(category: "läpivientivahvike", manufacturer: "weber", name: "webertec PC Läpivientikappale"),
        Product(category: "läpivientivahvike", manufacturer: "weber", name: "FM Kuitukangaspala"),
        Product(category: "kiinnityslaasti", manufacturer: "weber", name: "rex fix Saneerauslaasti"),
        Product(category: "kiinnityslaasti", manufacturer: "weber", name: "Multiglue"),
        Product(category: "kiinnityslaasti", manufacturer: "weber", name: "supra light fix Kevytlaasti"),
        Product(category: "kiinnityslaasti", manufacturer: "weber", name: "supra rapid light fix Nopea kevytlaasti"),
        Product(category: "kiinnityslaasti", manufacturer: "weber", name: "flex fix Superjoustava kiinnityslaasti"),
        Product(category: "kiinnityslaasti", manufacturer: "weber", name: "rock fix Kiinnityslaasti"),
        Product(category: "seinäsaumaus", manufacturer: "weber", name: "classic grout Saumalaasti"),
        Product(category: "seinäsaumaus", manufacturer: "weber", name: "rapid grout Saumalaasti"),
        Product(category: "seinäsaumaus", manufacturer: "weber", name: "weberepox easy Epoksisaumalaasti"),
        Product(category: "lattiasaumaus", manufacturer: "weber", name: "classic grout Saumalaasti"),
        Product(category: "lattiasaumaus", manufacturer: "weber", name: "rapid grout Saumalaasti"),
        Product(category: "lattiasaumaus", manufacturer: "weber", name: "weberepox easy Epoksisaumalaasti"),
        Product(category: "elastinen saumausmassa", manufacturer: "weber", name: "neutral silicone"),
        Product(category: "elastinen saumausmassa", manufacturer: "weber", name: "special silicone"),
        Product(category: "tasoite", manufacturer: "SCHÖNOX", name: "BM 10"),
        Product(category: "tasoite", manufacturer: "SCHÖNOX", name: "FS"),
        Product(category: "tasoite", manufacturer: "SCHÖNOX", name: "CLS"),
        Product(category: "tasoite", manufacturer: "SCHÖNOX", name: "HS 10"),
        Product(category: "tasoite", manufacturer: "SCHÖNOX", name: "HS 40S"),
        Product(category: "tasoite", manufacturer: "SCHÖNOX", name: "HS 50"),
        Product(category: "pohjuste (primer)", manufacturer: "SCHÖNOX", name: "KH"),
        Product(category: "pohjuste (primer)", manufacturer: "SCHÖNOX", name: "KH Fix"),
        Product(category: "pohjuste (primer)", manufacturer: "SCHÖNOX", name: "SHP"),
        Product(category: "vedeneriste", manufacturer: "SCHÖNOX", name: "HA"),
        Product(category: "vedeneriste", manufacturer: "SCHÖNOX", name: "HA Pro"),
        Product(category: "vedeneriste", manufacturer: "SCHÖNOX", name: "2K DS RAPID"),
        Product(category: "vedeneriste", manufacturer: "SCHÖNOX", name: "iFIX"),
        Product(category: "vedeneriste", manufacturer: "SCHÖNOX", name: "WSF"),
        Product(category: "kaivolaippa / lattiakaivovahvike", manufacturer: "SCHÖNOX", name: "MG Lattiakaivonläpivientikappale"),
        Product(category: "kaivolaippa / lattiakaivovahvike", manufacturer: "SCHÖNOX", name: "WetStop C"),
        Product(category: "kaivolaippa / lattiakaivovahvike", manufacturer: "SCHÖNOX", name: "WetStop KL"),
        Product(category: "nurkkavahvike / vahvikenauha", manufacturer: "SCHÖNOX", name: "Vedeneristysnauha"),
        Product(category: "nurkkavahvike / vahvikenauha", manufacturer: "SCHÖNOX", name: "WetStop Butyl"),
        Product(category: "nurkkavahvike / vahvikenauha", manufacturer: "SCHÖNOX", name: "WetStop sisäkulma"),
        Product(category: "nurkkavahvike / vahvikenauha", manufacturer: "SCHÖNOX", name: "WetStop ulkokulma"),
        Product(category: "läpivientivahvike", manufacturer: "SCHÖNOX", name: "WetStop putkiläpivienti"),
        Product(category: "kiinnityslaasti", manufacturer: "SCHÖNOX", name: "Q2 W"),
        Product(category: "kiinnityslaasti", manufacturer: "SCHÖNOX", name: "Q4 RAPID"),
        Product(category: "kiinnityslaasti", manufacturer: "SCHÖNOX", name: "Q6"),
        Product(category: "kiinnityslaasti", manufacturer: "SCHÖNOX", name: "Q6 W"),
        Product(category: "kiinnityslaasti", manufacturer: "SCHÖNOX", name: "Q8"),
        Product(category: "kiinnityslaasti", manufacturer: "SCHÖNOX", name: "Q9 W"),
        Product(category: "kiinnityslaasti", manufacturer: "SCHÖNOX", name: "Q12"),
        Product(category: "seinäsaumaus", manufacturer: "SCHÖNOX", name: "CF DESIGN"),
        Product(category: "seinäsaumaus", manufacturer: "SCHÖNOX", name: "SF DESIGN"),
        Product(category: "lattiasaumaus", manufacturer: "SCHÖNOX", name: "CF DESIGN"),
        Product(category: "lattiasaumaus", manufacturer: "SCHÖNOX", name: "SF DESIGN"),
        Product(category: "elastinen saumausmassa", manufacturer: "SCHÖNOX", name: "ES"),
        Product(category: "elastinen saumausmassa", manufacturer: "SCHÖNOX", name: "MES Plus"),
        Product(category: "elastinen saumausmassa", manufacturer: "SCHÖNOX", name: "WD FLEX"),
        Product(category: "tasoite", manufacturer: "ARDEX", name: "B 12 Märkätilatasoite"),
        Product(category: "tasoite", manufacturer: "ARDEX", name: "AM 100 Täyttömassa"),
        Product(category: "tasoite", manufacturer: "ARDEX", name: "K 75 Oikaisumassa"),
        Product(category: "tasoite", manufacturer: "ARDEX", name: "K 70 NEW Oikaisumassa"),
        Product(category: "tasoite", manufacturer: "ARDEX", name: "A 45 Korjausmassa"),
        Product(category: "tasoite", manufacturer: "ARDEX", name: "A 31 Pikatasoite"),
        Product(category: "tasoite", manufacturer: "ARDEX", name: "F 5 Viimeistelytasoite"),
        Product(category: "pohjuste (primer)", manufacturer: "ARDEX", name: "P 51"),
        Product(category: "pohjuste (primer)", manufacturer: "ARDEX", name: "P 2 D"),
        Product(category: "pohjuste (primer)", manufacturer: "ARDEX", name: "P 82"),
        Product(category: "pohjuste (primer)", manufacturer: "ARDEX", name: "P 7"),
        Product(category: "vedeneriste", manufacturer: "ARDEX", name: "S 1-K PLUS"),
        Product(category: "vedeneriste", manufacturer: "ARDEX", name: "8+9"),
        Product(category: "vedeneriste", manufacturer: "ARDEX", name: "8+9 LW"),
        Product(category: "kaivolaippa / lattiakaivovahvike", manufacturer: "ARDEX", name: "STA Kaivokappale"),
        Product(category: "nurkkavahvike / vahvikenauha", manufacturer: "ARDEX", name: "SK 12 Vahvistusnauha"),
        Product(category: "nurkkavahvike / vahvikenauha", manufacturer: "ARDEX", name: "SK TRICOM"),
        Product(category: "läpivientivahvike", manufacturer: "ARDEX", name: "SRM Läpivientikappale"),
        Product(category: "kiinnityslaasti", manufacturer: "ARDEX", name: "X 77"),
        Product(category: "kiinnityslaasti", manufacturer: "ARDEX", name: "X 77 S"),
        Product(category: "kiinnityslaasti", manufacturer: "ARDEX", name: "X 77 W"),
        Product(category: "kiinnityslaasti", manufacturer: "ARDEX", name: "X 78"),
        Product(category: "kiinnityslaasti", manufacturer: "ARDEX", name: "X 80"),
        Product(category: "kiinnityslaasti", manufacturer: "ARDEX", name: "X 90"),
        Product(category: "kiinnityslaasti", manufacturer: "ARDEX", name: "X 32"),
        Product(category: "kiinnityslaasti", manufacturer: "ARDEX", name: "S 48"),
        Product(category: "kiinnityslaasti", manufacturer: "ARDEX", name: "WA Epoksikiinnitys"),
        Product(category: "seinäsaumaus", manufacturer: "ARDEX", name: "G8S FLEX"),
        Product(category: "seinäsaumaus", manufacturer: "ARDEX", name: "G10"),
        Product(category: "seinäsaumaus", manufacturer: "ARDEX", name: "FK"),
        Product(category: "seinäsaumaus", manufacturer: "ARDEX", name: "GK"),
        Product(category: "seinäsaumaus", manufacturer: "ARDEX", name: "RG 12"),
        Product(category: "seinäsaumaus", manufacturer: "ARDEX", name: "WA Epoksisaumausaine"),
        Product(category: "lattiasaumaus", manufacturer: "ARDEX", name: "G8S FLEX"),
        Product(category: "lattiasaumaus", manufacturer: "ARDEX", name: "G10"),
        Product(category: "lattiasaumaus", manufacturer: "ARDEX", name: "FK"),
        Product(category: "lattiasaumaus", manufacturer: "ARDEX", name: "GK"),
        Product(category: "lattiasaumaus", manufacturer: "ARDEX", name: "RG 12"),
        Product(category: "lattiasaumaus", manufacturer: "ARDEX", name: "WA Epoksisaumausaine"),
        Product(category: "elastinen saumausmassa", manufacturer: "ARDEX", name: "SE Märkätilasilikoni"),
        Product(category: "elastinen saumausmassa", manufacturer: "ARDEX", name: "ST Luonnonkivisilikoni"),
        Product(category: "tasoite", manufacturer: "Mapei", name: "Nivoplan 350"),
        Product(category: "tasoite", manufacturer: "Mapei", name: "Planipatch"),
        Product(category: "tasoite", manufacturer: "Mapei", name: "Ultraplan Eco"),
        Product(category: "tasoite", manufacturer: "Mapei", name: "Topcem Pronto"),
        Product(category: "pohjuste (primer)", manufacturer: "Mapei", name: "Primer G"),
        Product(category: "pohjuste (primer)", manufacturer: "Mapei", name: "Primer VT Plus"),
        Product(category: "pohjuste (primer)", manufacturer: "Mapei", name: "Eco Prim Grip Plus"),
        Product(category: "vedeneriste", manufacturer: "Mapei", name: "Mapegum WPS"),
        Product(category: "kaivolaippa / lattiakaivovahvike", manufacturer: "Mapei", name: "Mapeband B DC"),
        Product(category: "nurkkavahvike / vahvikenauha", manufacturer: "Mapei", name: "Mapeband B T"),
        Product(category: "nurkkavahvike / vahvikenauha", manufacturer: "Mapei", name: "Mapeband Easy"),
        Product(category: "nurkkavahvike / vahvikenauha", manufacturer: "Mapei", name: "Mapeguard ST"),
        Product(category: "nurkkavahvike / vahvikenauha", manufacturer: "Mapei", name: "Mapeguard IC/EC"),
        Product(category: "läpivientivahvike", manufacturer: "Mapei", name: "Mapeguard PC"),
        Product(category: "läpivientien tiivistysmassa", manufacturer: "Mapei", name: "Mapeflex MS 45"),
        Product(category: "kiinnityslaasti", manufacturer: "Mapei", name: "Ultralite S1"),
        Product(category: "kiinnityslaasti", manufacturer: "Mapei", name: "Keraflex Maxi S1"),
        Product(category: "kiinnityslaasti", manufacturer: "Mapei", name: "Elastorapid"),
        Product(category: "kiinnityslaasti", manufacturer: "Mapei", name: "Keraquick S1"),
        Product(category: "kiinnityslaasti", manufacturer: "Mapei", name: "Adesilex P9"),
        Product(category: "seinäsaumaus", manufacturer: "Mapei", name: "Ultracolor Plus"),
        Product(category: "seinäsaumaus", manufacturer: "Mapei", name: "Keracolor FF"),
        Product(category: "seinäsaumaus", manufacturer: "Mapei", name: "Kerapoxy"),
        Product(category: "seinäsaumaus", manufacturer: "Mapei", name: "Kerapoxy CQ"),
        Product(category: "lattiasaumaus", manufacturer: "Mapei", name: "Ultracolor Plus"),
        Product(category: "lattiasaumaus", manufacturer: "Mapei", name: "Keracolor FF"),
        Product(category: "lattiasaumaus", manufacturer: "Mapei", name: "Kerapoxy"),
        Product(category: "lattiasaumaus", manufacturer: "Mapei", name: "Kerapoxy CQ"),
        Product(category: "elastinen saumausmassa", manufacturer: "Mapei", name: "Mapesil AC"),
        Product(category: "elastinen saumausmassa", manufacturer: "Mapei", name: "Mapesil LM")
    ]
    static let fireProducts: [String: [String]] = [
        "Sewatek": ["S-sarja","S-sarja metalli- ja komposiittiputkille","S-sarja muoviputkille ja kaapeleille","H-sarja","H-sarja metalli- ja komposiittiputkille","H-sarjan välipohjamoduulit","H2-läpivienti","LVP","D2-läpivienti","Multiläpivienti","Multiläpivienti ja metallilaippa","Wrap","Palokatkomansetti","Muunnosmansetti","SWT-100","SWT-105","Vuodonilmaisin palokatkolla"],
        "Hilti": ["CFS-C P","CFS-C EL","CFS-B","CFS-W SG","CFS-W EL","CFS-W P","CFS-CC","CFS-M RG","CFS-S ACR","CFS-S SIL","CFS-CT","CFS-CT B","CFS-BL","CFS-FS","CFS-D 25","CFS-SL GA","CFS-CID","CFS-F FX"],
        "Soudal": ["Firecryl FR","Soudafoam FR 2K","Fire Blanket","Soudacompound FR","FIREBOARD 1-S","FIREBOARD 2-S","Soudagraphite FR","Soudawrap FR","Soudawrap P FR","Soudagum FR CP","Acryrub FR PS","Soudagum FR","Fire Board Pro"],
        "Bison": []
    ]
    static func manufacturers(for category: String) -> [String] {
        Array(Set(wetProducts.filter { $0.category == category }.map(\.manufacturer))).sorted()
    }
    static func products(for category: String, manufacturer: String) -> [String] {
        wetProducts.filter { $0.category == category && $0.manufacturer == manufacturer }.map(\.name)
    }
}

enum ProMaterialFamily {
    static let categories: Set<String> = [
        "pohjuste (primer)", "vedeneriste", "kaivolaippa / lattiakaivovahvike",
        "nurkkavahvike / vahvikenauha", "läpivientivahvike",
        "läpivientien tiivistysmassa", "kiinnityslaasti"
    ]
    static func otherManufacturers(_ items: [ProMaterialEntry], excluding id: UUID) -> Set<String> {
        Set(items.filter {
            $0.id != id && categories.contains($0.category) && !$0.manufacturer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }.map { $0.manufacturer.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() })
    }
    static func allowed(_ name: String, category: String, items: [ProMaterialEntry], excluding id: UUID) -> Bool {
        guard categories.contains(category) else { return true }
        let other = otherManufacturers(items, excluding: id)
        return other.isEmpty || other == Set([name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()])
    }
}
