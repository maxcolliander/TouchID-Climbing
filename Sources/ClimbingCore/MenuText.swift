import Foundation

/// What the panel says, and the icon in the menu bar.
public struct MenuText: Equatable, Sendable {
    public var headline: String
    public var detail: String
    public var toggle: String
    public var symbol: String

    /// English like the rest of the panel, with your region's way of writing dates and times.
    public static var locale: Locale {
        Locale(languageCode: .english, languageRegion: Locale.current.region)
    }

    public init(
        _ status: ClimbingEngine.Status, now: Date = .now,
        calendar: Calendar = .autoupdatingCurrent, locale: Locale = MenuText.locale
    ) {
        let format = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
        toggle = status.touchIDIsOn ? "Switch to Password Now" : "Switch Back to Touch ID"
        symbol = status.touchIDIsOn ? "touchid" : "figure.climbing"

        if case .cannotSwitch(let reason) = status.problem {
            headline = "Can’t switch Touch ID. Run install.sh again."
            detail = reason
            symbol = "exclamationmark.triangle"
        } else if let current = status.current {
            let end = Self.describe(current.end, now: now, calendar: calendar, format: format)
            headline = "Password only"
            detail = current.climb.map { "Resting after “\($0)” until \(end)" } ?? "Until \(end). You switched this on."
        } else {
            headline = status.touchIDIsOn ? "Touch ID is on" : "Touch ID is off, but not because of climbing"
            if status.problem == .noCalendarAccess {
                detail = "No access to your calendar"
            } else if let next = status.next {
                let start = next.start.formatted(
                    format.weekday(.abbreviated).day().month(.abbreviated).hour().minute())
                detail = "Password only from \(start), after “\(next.climb ?? "")”"
            } else {
                detail = "No climbing in the next two weeks"
            }
        }
    }

    /// Such as "tomorrow at 20:00". Ending at midnight means all of the day before.
    private static func describe(_ end: Date, now: Date, calendar: Calendar, format: Date.FormatStyle) -> String {
        let isMidnight = calendar.startOfDay(for: end) == end
        let lastDay = isMidnight ? end.addingTimeInterval(-1) : end
        let time = end.formatted(format.hour().minute())
        if calendar.isDate(lastDay, inSameDayAs: now) { return isMidnight ? "midnight" : time }

        let tomorrow = calendar.date(byAdding: .day, value: 1, to: now)!
        let day = calendar.isDate(lastDay, inSameDayAs: tomorrow)
            ? "tomorrow" : lastDay.formatted(format.weekday(.abbreviated).day().month(.abbreviated))
        return isMidnight ? "the end of \(day)" : "\(day) at \(time)"
    }
}
