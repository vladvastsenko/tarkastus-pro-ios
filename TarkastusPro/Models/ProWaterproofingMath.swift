import Foundation

// Pure arithmetic only. Units must be explicitly confirmed as matching.
// No manufacturer limits are inferred from a selected product.
enum ProWaterproofingMath {
    static func actualPerArea(area: String, total: String) -> Decimal? {
        guard let a = ProMoistureMath.decimal(area), a > 0, let t = ProMoistureMath.decimal(total), t >= 0 else { return nil }
        let result = t / a
        return result.isNaN ? nil : result
    }
    static func requiredTotal(area: String, rate: String) -> Decimal? {
        guard let a = ProMoistureMath.decimal(area), a > 0, let r = ProMoistureMath.decimal(rate), r >= 0 else { return nil }
        let result = a * r
        return result.isNaN ? nil : result
    }
    static func display(_ value: Decimal?) -> String {
        guard var value else { return "—" }
        var result = Decimal()
        NSDecimalRound(&result, &value, 3, .plain)
        return NSDecimalNumber(decimal: result).stringValue
    }
}
