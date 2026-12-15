import Foundation

// Evidence checks ported from Android Pro; a missing-field check is not approval.
// Date strings use the same local ISO date/time format as Android, with a
// fixed UTC calendar for elapsed civil time (no implicit time-zone conversion).
enum ProMoistureEvidence {
    private static func date(_ raw: String) -> Date? {
        let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        for pattern in ["yyyy-MM-dd'T'HH:mm:ss", "yyyy-MM-dd'T'HH:mm"] {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.calendar = Calendar(identifier: .gregorian)
            formatter.timeZone = TimeZone(secondsFromGMT: 0)
            formatter.dateFormat = pattern
            formatter.isLenient = false
            if let date = formatter.date(from: value), formatter.string(from: date) == value { return date }
        }
        return nil
    }
    static func issues(_ input: [String: String]) -> [String] {
        let v = ProMoistureMath.projected(input)
        func raw(_ key: String) -> String { v[key] ?? "" }
        func blank(_ key: String) -> Bool { raw(key).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        func number(_ key: String) -> Decimal? { ProMoistureMath.decimal(raw(key)) }
        func valid(_ key: String, _ check: (Decimal) -> Bool) -> Bool { number(key).map(check) ?? false }
        let method = raw("method"), unit = raw("unit"), instrument = raw("instrument")
        var issues: [String] = []
        func require(_ key: String, _ condition: Bool) { if !condition && !issues.contains(key) { issues.append(key) } }
        for key in ["material", "instrument"] { require(key, !blank(key)) }
        require("unit", ProMoistureDevices.units(method: method, instrument: instrument).contains(unit))
        require("value", valid("value") { n in
            guard n >= 0 else { return false }
            if ["rh", "cmPct"].contains(unit) { return n <= 100 }
            if unit == "deviceMass" && instrument.caseInsensitiveCompare("Tramex CME5") == .orderedSame { return n <= 6 }
            if unit == "deviceMass" && instrument.caseInsensitiveCompare("Tramex CMEX5") == .orderedSame { return n <= Decimal(string: "6.9")! }
            return true
        })
        let measured = date(raw("date"))
        require("date", measured != nil)
        for key in ["depth", "uncertainty"] where !blank(key) { require(key, valid(key) { $0 >= 0 }) }
        for key in ["airRh", "limit"] where !blank(key) { require(key, valid(key) { (0...100).contains($0) }) }
        for key in ["airTemp", "sampleTemp"] where !blank(key) { require(key, valid(key) { $0 >= Decimal(string: "-273.15")! }) }
        if !blank("assessmentDepth") { require("assessmentDepth", valid("assessmentDepth") { $0 > 0 }) }
        if !["rh", "cmPct", "dryMassPct", "rbkFinal"].contains(unit) { require("scale", !blank("scale")) }
        let prep = date(raw("prepared")), stable = date(raw("stabilized")), inserted = date(raw("probeTime"))
        if ["borehole", "sample", "monitor", "hood", "rbkConcrete", "rbkScreed"].contains(method) {
            require("prepared", prep != nil)
            require("stabilized", stable != nil)
            if let prep, let stable, let measured { require("stabilized", prep <= stable && stable <= measured) }
        }
        if ["borehole", "rbkConcrete"].contains(method) {
            require("probeTime", inserted != nil)
            if let inserted, let prep, let stable { require("probeTime", prep <= inserted && inserted <= stable) }
        }
        switch method {
        case "carbide":
            for key in ["sampleMass", "testMinutes", "screedThickness"] { require(key, valid(key) { $0 > 0 }) }
            require("pressure", valid("pressure") { $0 >= 0 })
            for key in ["sampleRange", "heating", "coveringType", "protocol"] { require(key, !blank(key)) }
        case "gravimetric":
            require("value", ProMoistureMath.calculated(v) != nil)
            for key in ["ovenTemp", "testMinutes"] { require(key, valid(key) { $0 > 0 }) }
            require("dryEnd", raw("dryEnd") == "yes")
            for key in ["sampleRange", "protocol"] { require(key, !blank(key)) }
        case "hood":
            require("seal", raw("seal") == "yes")
            require("protocol", !blank("protocol"))
            require("requiredWait", valid("requiredWait") { $0 > 0 })
            if let prep, let stable, let minutes = number("requiredWait") {
                require("requiredWait", stable.timeIntervalSince(prep) / 60 >= NSDecimalNumber(decimal: minutes).doubleValue)
            }
        case "rbkConcrete", "rbkScreed":
            require("value", ProMoistureMath.rbkFinal(v) != nil)
            require("rbkRaw", valid("rbkRaw") { (0...100).contains($0) })
            require("sampleTemp", valid("sampleTemp") { (15...25).contains($0) })
            for key in ["serial", "calibration", "protocol", "rbkEvidence", "conditions"] { require(key, !blank(key)) }
            if method == "rbkConcrete" {
                require("depth", valid("depth") { $0 > 0 })
                let hmp = instrument.localizedCaseInsensitiveContains("HMP40S")
                let testo = instrument.caseInsensitiveCompare("Testo 605-H1 (RBK)") == .orderedSame
                if hmp || testo {
                    let maximum = Decimal(testo ? 90 : 170)
                    require("depth", valid("depth") { $0 >= 35 && $0 <= maximum })
                    if let prep, let inserted, let measured {
                        require("probeTime", (259200...432000).contains(inserted.timeIntervalSince(prep)) &&
                                measured.timeIntervalSince(inserted) >= 259200 &&
                                measured.timeIntervalSince(prep) <= 864000)
                    }
                }
            } else {
                require("screedThickness", valid("screedThickness") { $0 > 0 })
                require("sampleRange", !blank("sampleRange"))
            }
        case "borehole":
            if instrument.localizedCaseInsensitiveContains("SHM40") || instrument.localizedCaseInsensitiveContains("HMP40S") {
                if let prep, let measured, let inserted, let stable {
                    require("date", measured.timeIntervalSince(prep) >= 259200)
                    require("stabilized", stable.timeIntervalSince(inserted) >= 1800)
                }
            }
        default: break
        }
        return issues
    }
}
