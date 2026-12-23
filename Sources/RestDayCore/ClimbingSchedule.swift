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
    /// English and Swedish. A keyword also counts inside a longer word, so "klättr" finds "inomhusklättring".
    public static let defaultKeywords = ["climb", "bould", "klättr", "klätter"]

    public var keywords: [String]
    public var calendar: Calendar

    public init(keywords: [String] = defaultKeywords, calendar: Calendar) {
        self.keywords = keywords
        self.calendar = calendar
    }

    /// Looks for a keyword in the event's title, its location, the name of its calendar and the tags in its notes.
    public func isClimbing(_ event: CalendarEvent) -> Bool {
        ([event.title, event.location, event.calendarName] + Self.tags(in: event.notes)).contains { text in
            keywords.contains { text.range(of: $0, options: [.caseInsensitive, .diacriticInsensitive]) != nil }
        }
    }

    /// Words like "#climbing", since calendar events have no tags of their own.
    ///
    /// The rest of the notes doesn't count: invitations and bookings can mention climbing in passing.
    /// Nor does the "#" inside a link, as in "example.com/#climbing".
    static func tags(in notes: String) -> [String] {
        notes.matches(of: /(?:^|[^\w\/])(#[\w\-]+)/).map { String($0.1) }
    }

    /// From the end of the session until the end of the next day.
    ///
    /// A dedicated climbing day or a trip has no session end, so it counts from the following midnight,
    /// and every day it covers is a climbing day.
    public func period(after event: CalendarEvent) -> PasswordPeriod {
        let coversWholeDays = event.isAllDay || event.end.timeIntervalSince(event.start) >= 24 * 60 * 60
        guard coversWholeDays else {
            return PasswordPeriod(
                start: max(event.start, event.end), end: midnight(2, daysAfter: event.start), climb: event.title)
        }
        // An all-day event ends at 23:59:59 or at the next midnight. A second earlier is its last day in both cases.
        let lastMoment = max(event.start, event.end.addingTimeInterval(-1))
        return PasswordPeriod(
            start: midnight(1, daysAfter: event.start), end: midnight(2, daysAfter: lastMoment), climb: event.title)
    }

    /// For when you switch to the password yourself: from now until the end of tomorrow.
    public func period(from now: Date) -> PasswordPeriod {
        PasswordPeriod(start: now, end: midnight(2, daysAfter: now), climb: nil)
    }

    func midnight(_ days: Int, daysAfter date: Date) -> Date {
        calendar.startOfDay(for: calendar.date(byAdding: .day, value: days, to: date)!)
    }
}
