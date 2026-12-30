import Foundation

/// Counts actual authored upgrade steps, not resource cost, power or elapsed time.
/// A zero-target plan has no meaningful percentage.
public struct UpgradeProgress: Equatable, Sendable {
    public let total: Int
    public let remaining: Int
    public var completed: Int { total - remaining }
    public var fractionCompleted: Double? {
        total == 0 ? nil : Double(completed) / Double(total)
    }
    /// Truncate to tenths of a percent so a nearly complete plan never shows 100%.
    public var displayFraction: Double? {
        total == 0 ? nil : Double(completed * 1000 / total) / 1000
    }

    init(total: Int, remaining: Int) {
        self.total = total
        self.remaining = remaining
    }
}
