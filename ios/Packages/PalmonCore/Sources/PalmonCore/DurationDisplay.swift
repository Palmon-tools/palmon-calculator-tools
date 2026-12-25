import Foundation

/// Web calculators use elapsed durations, with fixed 86,400-second days.
/// Compact output follows the exact web fmtTime rules, not a calendar formatter.
public enum DurationDisplay {
    public static func webCompact(_ seconds: Double) -> String {
        guard seconds.isFinite, seconds >= 0, seconds < Double(Int64.max) else { return "—" }
        if seconds == 0 { return "0s" }
        let days = Int64(floor(seconds/86400))
        var remaining = seconds - Double(days)*86400
        let hours = Int64(floor(remaining/3600)); remaining -= Double(hours)*3600
        let minutes = Int64(floor(remaining/60)); remaining -= Double(minutes)*60
        var parts: [String] = []
        if days > 0 { parts.append("\(days)d") }
        if hours > 0 { parts.append("\(hours)h") }
        if minutes > 0 && days == 0 { parts.append("\(minutes)m") }
        if days == 0 && hours == 0 && minutes == 0 {
            parts.append("\(Int64(remaining.rounded(.toNearestOrAwayFromZero)))s")
        }
        return parts.joined(separator:" ")
    }

    /// Show every elapsed unit; never round away leftover minutes or seconds.
    public static func exact(_ seconds: Double, locale: Locale = .current) -> String {
        guard seconds.isFinite, seconds >= 0, seconds < Double(Int64.max) else { return "—" }
        let whole = Int64(seconds)
        let days = whole/86400
        let hours = (whole%86400)/3600
        let minutes = (whole%3600)/60
        let remainder = Double(whole%60) + (seconds-Double(whole))
        var parts: [String] = []
        if days > 0 { parts.append("\(days)d") }
        if hours > 0 || days > 0 { parts.append("\(hours)h") }
        if minutes > 0 || hours > 0 || days > 0 { parts.append("\(minutes)m") }
        let sec = remainder.formatted(.number.precision(.fractionLength(0...6)).locale(locale))
        parts.append(sec+"s")
        return parts.joined(separator:" ")
    }
}
