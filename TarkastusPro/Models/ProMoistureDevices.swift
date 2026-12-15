import Foundation
enum ProMoistureDevices {
    struct Device { let name: String; let url: String; let methods: [String] }
    static let all: [Device] = [
        Device(name: "Testo 605-H1 (RBK)", url: "https://www.rbk.nu/UserFiles/Fuktmatningsmanualen/Ver-71/Flik_10_ver_7_0.pdf", methods: ["rbkConcrete"]),
        Device(name: "Vaisala HMP40S (RBK)", url: "https://www.rbk.nu/UserFiles/Fuktmatningsmanualen/Ver-71/Flik_11_ver_7_0.pdf", methods: ["rbkConcrete"]),
        Device(name: "Vaisala SHM40 / HMP40S", url: "https://www.vaisala.com/fi/products/instruments-sensors-and-other-measurement-devices/instruments-industrial-measurements/shm40", methods: ["borehole"]),
        Device(name: "Gann Hydromette BL Compact B 2", url: "https://www.gann.de/en/products/handhelds/electronic-moisture-meters/blue-product-series/bl-compact-b-2", methods: ["surface"]),
        Device(name: "Gann Hydromette BL Compact", url: "https://www.gann.de/en/products/handhelds/electronic-moisture-meters/blue-product-series/bl-compact", methods: ["pin"]),
        Device(name: "Tramex CME5", url: "https://tramexmeters.com/cme5-concrete-moisture-encounter", methods: ["surface"]),
        Device(name: "Testo 606-2", url: "https://www.testo.com/en-FI/testo-606-2/p/0560-6062", methods: ["pin"]),
        Device(name: "Protimeter SurveyMaster", url: "https://www.protimeter.com/surveymaster-2024-model", methods: ["surface","pin"]),
        Device(name: "Tramex CMEX5", url: "https://tramexmeters.com/moisture-meters/cmex5-concrete-moisture-encounter", methods: ["surface"]),
        Device(name: "Tramex CMEX5 + Hygro-i2", url: "https://tramexmeters.com/sensors/Hygro-i2-Relative-Humidity-Probes/starter-pack-astm-f2170", methods: ["borehole"]),
        Device(name: "Testo 606-1", url: "https://www.testo.com/en-FI/testo-606-1/p/0560-6060", methods: ["pin"]),
        Device(name: "Gann Hydromette BL Compact B 3", url: "https://www.gann.de/en/products/handhelds/electronic-moisture-meters/blue-product-series/bl-compact-b-3", methods: ["surface"]),
        Device(name: "Gann Hydromat CM-B Standard", url: "https://www.gann.de/en/products/handhelds/cm-moisture-analyzers/cm-b-standard", methods: ["carbide"]),
        Device(name: "Gann Hydromat CM-P Pro", url: "https://www.gann.de/en/products/handhelds/cm-moisture-analyzers/cm-p-pro", methods: ["carbide"]),
        Device(name: "Gann Hydromat CM-B Pro", url: "https://www.gann.de/en/products/handhelds/cm-moisture-analyzers/cm-b-pro", methods: ["carbide"]),
        Device(name: "Tramex MRH III + Hygrohood", url: "https://tramexmeters.com/perch/resources/downloads/user-guides/mrh3-online-user-guide.pdf", methods: ["hood"]),
        Device(name: "Trotec BM31", url: "https://fi.trotec.com/shop/kosteusilmaisin-bm31.html", methods: ["surface"])
    ]
    static func units(method: String, instrument: String) -> [String] {
        let name = instrument.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let device = all.first(where: { $0.name.caseInsensitiveCompare(name) == .orderedSame }) else { return ProSchema.units(for: method) }
        guard device.methods.contains(method) else { return [] }
        switch device.name {
        case "Tramex CME5", "Tramex CMEX5": return ["index", "deviceMass"]
        case "Protimeter SurveyMaster": return method == "surface" ? ["index"] : ["wme", "mass"]
        case "Testo 606-1", "Testo 606-2", "Gann Hydromette BL Compact": return ["mass"]
        default: return method == "surface" ? ["index"] : ProSchema.units(for: method)
        }
    }
}
