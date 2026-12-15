import Foundation

// Port of Android Pro MoistureReportModel.kt (integration/pro-release-candidate).
// Arithmetic only: does not establish measurement validity, RBK authorization
// or suitability for covering. Calibration/uncertainty are supplied externally.
enum ProMoistureMath {
    static func decimal(_ raw: String) -> Decimal? {
        let s = raw.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: ".")
        guard s.utf8.count <= 32,
              s.range(of: #"^[+-]?(?:[0-9]+(?:\.[0-9]+)?|\.[0-9]+)$"#, options: .regularExpression) != nil,
              let value = Decimal(string: s, locale: Locale(identifier: "en_US_POSIX")), !value.isNaN else { return nil }
        return value
    }
    private static func rounded(_ n: Decimal, scale: Int) -> Decimal {
        var input = n
        var output = Decimal()
        NSDecimalRound(&output, &input, scale, .plain)
        return output
    }
    private static func text(_ n: Decimal) -> String? {
        guard !n.isNaN else { return nil }
        let s = NSDecimalNumber(decimal: n).stringValue
        return s.count <= 32 ? s : nil
    }
    static func gravimetric(wet: String, dry: String) -> String? {
        guard let w = decimal(wet), let d = decimal(dry), d > 0, w >= d else { return nil }
        return text(rounded((w - d) * 100 / d, scale: 3))
    }
    static func screedCorrection(temperature: String) -> Decimal? {
        guard let t = decimal(temperature), t >= 15, t <= 25 else { return nil }
        return rounded((20 - t) / 5, scale: 1)
    }
    static func knownCapacity(instrument: String) -> Decimal? {
        switch instrument.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "vaisala hmp40s (rbk)", "testo 605-h1 (rbk)": return Decimal(string: "0.5")
        default: return nil
        }
    }
    static func rbkFinal(_ v: [String: String]) -> String? {
        let method = v["method"] ?? ""
        guard ["rbkConcrete", "rbkScreed"].contains(method) else { return nil }
        func amount(_ key: String) -> Decimal? {
            guard let n = decimal(v[key] ?? ""), rounded(n, scale: 1) == n else { return nil }
            return n
        }
        guard let calibrated = amount("rbkCalibrated"), (0...100).contains(calibrated),
              let temp = amount("rbkTempCorrection"),
              let capacity = amount("rbkCapacityCorrection"), (0...100).contains(capacity),
              let uncertainty = amount("uncertainty"), (0...100).contains(uncertainty) else { return nil }
        if method == "rbkScreed" {
            guard let expected = screedCorrection(temperature: v["sampleTemp"] ?? ""), temp == expected else { return nil }
        }
        if let expected = knownCapacity(instrument: v["instrument"] ?? ""), capacity != expected { return nil }
        let corrected = calibrated + temp + capacity
        guard (0...100).contains(corrected) else { return nil }
        return text(rounded(corrected + uncertainty, scale: method == "rbkConcrete" ? 1 : 0))
    }
    static func calculated(_ v: [String: String]) -> String? {
        switch v["method"] {
        case "gravimetric": return gravimetric(wet: v["wetMass"] ?? "", dry: v["dryMass"] ?? "")
        case "rbkConcrete", "rbkScreed": return rbkFinal(v)
        default: return nil
        }
    }
    static func isCalculated(_ method: String) -> Bool {
        ["gravimetric", "rbkConcrete", "rbkScreed"].contains(method)
    }
    static func visible(_ key: String, method: String, unit: String) -> Bool {
        let rbk = ["rbkConcrete", "rbkScreed"].contains(method)
        switch key {
        case "sampleMass", "pressure", "heating", "coveringType": return method == "carbide"
        case "screedThickness": return ["carbide", "rbkScreed"].contains(method)
        case "sampleRange": return ["carbide", "gravimetric", "rbkScreed"].contains(method)
        case "testMinutes": return ["carbide", "gravimetric"].contains(method)
        case "rbkRaw", "rbkCalibrated", "rbkTempCorrection", "rbkCapacityCorrection", "rbkEvidence": return rbk
        case "wetMass", "dryMass", "ovenTemp", "dryEnd": return method == "gravimetric"
        case "requiredWait", "seal": return method == "hood"
        case "protocol": return ["carbide", "hood", "gravimetric"].contains(method) || rbk
        case "prepared", "stabilized": return ["borehole", "sample", "monitor", "hood"].contains(method) || rbk
        case "probeTime": return ["borehole", "rbkConcrete"].contains(method)
        case "depth": return !["hood", "rbkScreed"].contains(method)
        case "assessmentDepth": return unit == "rh" && ["borehole", "sample", "monitor"].contains(method)
        case "limit", "scope", "source", "reviewed": return ["rh", "cmPct"].contains(unit)
        case "series", "reference": return !rbk
        case "scale": return !["rh", "cmPct", "dryMassPct", "rbkFinal"].contains(unit)
        default: return true
        }
    }
    // Project the calculated values from the actual current evidence; never
    // reuse an obsolete result if a mass or correction has changed.
    static func projected(_ input: [String: String]) -> [String: String] {
        let method = input["method"] ?? ""
        let unit = input["unit"] ?? ""
        var result = input.filter { visible($0.key, method: method, unit: unit) }
        result.removeValue(forKey: "reviewed")
        if isCalculated(method) {
            result["value"] = calculated(result)
        }
        return result
    }
}
