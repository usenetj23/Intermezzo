import Foundation

/// Text typed by the person (task, project, client, notes) going into a CSV cell.
public enum CSVCell {
    private static let formulaStarts: Set<Character> = ["=", "+", "-", "@", "\t", "\r"]

    /// A cell starting with a formula sign would run as a formula in Excel or Numbers (CSV injection): a leading
    /// apostrophe keeps it plain text. Only for free text; numbers and dates never pass through here.
    public static func text(_ value: String) -> String {
        guard let first = value.first, formulaStarts.contains(first) else { return value }
        return "'" + value
    }
}
