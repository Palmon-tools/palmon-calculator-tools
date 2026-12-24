/// Stable internal identifiers, independent of UI translations or catalog IDs.
public enum CalculatorTool: String, CaseIterable, Identifiable, Codable, Sendable {
    case technology
    case buildings
    case achievements

    public var id: String { rawValue }
}
