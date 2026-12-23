import Foundation

/// The words and the icon in the menu bar.
public struct MenuText: Equatable, Sendable {
    public var headline: String
    public var detail: String
    public var toggle: String
    public var symbol: String

    /// English like the rest of the menu, with your region's way of writing dates and times.
    public static var locale: Locale {
        Locale(languageCode: .english, languageRegion: Locale.current.region)
    }

    public init(
        _ status: BoulderingEngine.Status, now: Date = .now,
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
            let lastDay = current.end.addingTimeInterval(-1)
            let tomorrow = calendar.date(byAdding: .day, value: 1, to: now)!
            if calendar.isDate(lastDay, inSameDayAs: now) {
                headline = "Password only for the rest of today"
            } else if calendar.isDate(lastDay, inSameDayAs: tomorrow) {
                headline = "Password only through tomorrow"
            } else {
                headline = "Password only through \(lastDay.formatted(format.weekday(.wide)))"
            }
            detail = current.climb.map { "After “\($0)”" } ?? "You switched this on"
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
}
