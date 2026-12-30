import Foundation

/// Display only. The underlying amount remains an exact Int64. Always use M/B.
public enum ResourceDisplay {
    public static func compact(_ amount: Int64, locale: Locale = .current) -> String {
        let scale: Double
        let suffix: String
        if amount >= 1_000_000_000 { scale = 1_000_000_000; suffix = " B" }
        else if amount >= 1_000_000 { scale = 1_000_000; suffix = " M" }
        else { return amount.formatted(.number.locale(locale)) }
        return (Double(amount)/scale).formatted(.number.precision(.fractionLength(0...2)).locale(locale)) + suffix
    }
}
