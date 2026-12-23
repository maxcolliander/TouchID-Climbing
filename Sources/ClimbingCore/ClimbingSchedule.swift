import Foundation

/// The parts of a calendar event that the rules look at.
public struct CalendarEvent: Equatable, Sendable {
    public var title: String
    public var location: String
    public var notes: String
    public var calendarName: String
    public var start: Date
    public var end: Date
    public var isAllDay: Bool

    public init(
        title: String, location: String = "", notes: String = "", calendarName: String = "",
        start: Date, end: Date, isAllDay: Bool = false
    ) {
        self.title = title
        self.location = location
        self.notes = notes
        self.calendarName = calendarName
        self.start = start
        self.end = end
        self.isAllDay = isAllDay
    }
}

/// A stretch of time when the Mac should ask for the password instead of Touch ID.
public struct PasswordPeriod: Equatable, Sendable {
    public var start: Date
    public var end: Date
    /// The climbing event's title, or nil when you switched to the password yourself.
    public var climb: String?
}

/// Turns climbing in the calendar into password periods.
public struct ClimbingSchedule {
    public var settings: RestSettings
    public var calendar: Calendar

    public init(settings: RestSettings = RestSettings(), calendar: Calendar) {
        self.settings = settings
        self.calendar = calendar
    }

    /// Looks for a keyword in the event's title, its location, the name of its calendar and the tags in its notes.
    public func isClimbing(_ event: CalendarEvent) -> Bool {
        ([event.title, event.location, event.calendarName] + Self.tags(in: event.notes)).contains { text in
            settings.keywords.contains { text.range(of: $0, options: [.caseInsensitive, .diacriticInsensitive]) != nil }
        }
    }

    /// Words like "#climbing", since calendar events have no tags of their own.
    ///
    /// The rest of the notes doesn't count: invitations and bookings can mention climbing in passing.
    /// Nor does the "#" inside a link, as in "example.com/#climbing".
    static func tags(in notes: String) -> [String] {
        notes.matches(of: /(?:^|[^\w\/])(#[\w\-]+)/).map { String($0.1) }
    }

    /// From the end of the session, for as long as you rest.
    ///
    /// A dedicated climbing day ends at midnight. On a trip every day is a climbing day, so the password
    /// starts after the first one.
    public func period(after event: CalendarEvent) -> PasswordPeriod {
        // An all-day event ends at 23:59:59 or at the next midnight. A second earlier is its last day in both cases.
        let climbingEnds = event.isAllDay
            ? midnight(1, daysAfter: max(event.start, event.end.addingTimeInterval(-1)))
            : max(event.start, event.end)
        let coversWholeDays = event.isAllDay || event.end.timeIntervalSince(event.start) >= 24 * 60 * 60
        return PasswordPeriod(
            start: coversWholeDays ? midnight(1, daysAfter: event.start) : climbingEnds,
            end: endOfRest(after: climbingEnds), climb: event.title)
    }

    /// For when you switch to the password yourself: as if you had just climbed.
    public func period(from now: Date) -> PasswordPeriod {
        PasswordPeriod(start: now, end: endOfRest(after: now), climb: nil)
    }

    private func endOfRest(after climbingEnds: Date) -> Date {
        // Counted in days first, so that a day ends at the same time even when the clocks change.
        let rest = DateComponents(day: settings.restHours / 24, hour: settings.restHours % 24)
        return calendar.date(byAdding: rest, to: climbingEnds)!
    }

    func midnight(_ days: Int, daysAfter date: Date) -> Date {
        calendar.startOfDay(for: calendar.date(byAdding: .day, value: days, to: date)!)
    }
}
