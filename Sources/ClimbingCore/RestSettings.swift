import Foundation

/// What you can change in the app's panel.
public struct RestSettings: Equatable, Sendable {
    /// From an hour to three days.
    public static let restHourChoices = 1...72
    /// A keyword also counts inside a longer word, so "bould" finds "bouldering".
    public static let defaultKeywords = ["climb", "bould"]

    /// How long the password lasts after a climb.
    public var restHours = 24
    /// What to look for in the calendar. One that starts with "#" only finds tags.
    public var keywords = defaultKeywords

    public init() {}

    /// Adds what you typed: one keyword, or several with commas between them.
    public mutating func addKeywords(_ text: String) {
        for part in text.split(separator: ",") {
            let keyword = part.trimmingCharacters(in: .whitespacesAndNewlines)
            let isKnown = keywords.contains { $0.caseInsensitiveCompare(keyword) == .orderedSame }
            // On its own, "#" would find every tag.
            let isEmpty = keyword.allSatisfy { $0 == "#" }
            if !isKnown, !isEmpty { keywords.append(keyword) }
        }
    }
}
