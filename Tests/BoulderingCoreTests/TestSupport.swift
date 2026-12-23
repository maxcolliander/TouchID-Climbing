import Foundation

@testable import BoulderingCore

let stockholm: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Stockholm")!
    return calendar
}()

/// "2026-12-22 18:00" in Stockholm. 22 December 2026 is a Tuesday.
func date(_ text: String) -> Date {
    let format = Date.VerbatimFormatStyle(
        format: "\(year: .defaultDigits)-\(month: .twoDigits)-\(day: .twoDigits) \(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)):\(minute: .twoDigits)",
        locale: Locale(identifier: "en_SE"), timeZone: stockholm.timeZone, calendar: stockholm)
    return try! Date(text, strategy: format.parseStrategy)
}

func event(_ title: String, _ start: String, _ end: String, allDay: Bool = false) -> CalendarEvent {
    CalendarEvent(title: title, start: date(start), end: date(end), isAllDay: allDay)
}
