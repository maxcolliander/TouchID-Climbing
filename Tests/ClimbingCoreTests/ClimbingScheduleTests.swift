import Foundation
import Testing

@testable import ClimbingCore

struct ClimbingScheduleTests {
    let schedule = ClimbingSchedule(calendar: stockholm)

    @Test(arguments: [
        "Climbing with Sam", "BOULDERING", "Bouldring", "Climbing day", "Indoor climbing", "Rockclimbing",
    ])
    func findsClimbingInTheTitle(title: String) {
        #expect(schedule.isClimbing(event(title, "2026-12-22 18:00", "2026-12-22 20:00")))
    }

    @Test(arguments: ["Dentist", "Climate lecture", "Standup", ""])
    func ignoresOtherEvents(title: String) {
        #expect(!schedule.isClimbing(event(title, "2026-12-22 18:00", "2026-12-22 20:00")))
    }

    @Test func findsClimbingInTheLocationAndCalendarName() {
        var session = event("With Sam", "2026-12-22 18:00", "2026-12-22 20:00")
        session.location = "The Climbing Hall"
        #expect(schedule.isClimbing(session))
        session.location = ""
        session.calendarName = "Climbing"
        #expect(schedule.isClimbing(session))
    }

    @Test(arguments: [
        "#climbing", "#Bouldering", "Bring shoes #boulder, and tape", "Bring shoes\n#climb-outdoors", "(#climbing)",
        "<p>Bring shoes<br>#climbing</p>",
    ])
    func findsATagInTheNotes(notes: String) {
        var session = event("Training with Sam", "2026-12-22 18:00", "2026-12-22 20:00")
        session.notes = notes
        #expect(schedule.isClimbing(session))
    }

    @Test(arguments: [
        "We could go climbing after", "#dentist", "# climbing", "https://example.com/#climbing",
        "https://example.com/gyms#climbing",
    ])
    func ignoresTheRestOfTheNotes(notes: String) {
        var other = event("Lunch with Sam", "2026-12-22 12:00", "2026-12-22 13:00")
        other.notes = notes
        #expect(!schedule.isClimbing(other))
    }

    @Test func accentsDontMatter() {
        var settings = RestSettings()
        settings.keywords = ["rocódromo"]
        let schedule = ClimbingSchedule(settings: settings, calendar: stockholm)
        #expect(schedule.isClimbing(event("Rocodromo with Sam", "2026-12-22 18:00", "2026-12-22 20:00")))
    }

    @Test func aTagInTheTitleCountsToo() {
        #expect(schedule.isClimbing(event("Training with Sam #climbing", "2026-12-22 18:00", "2026-12-22 20:00")))
    }

    /// "#climb" leaves out "Climbing app meeting", which "climb" would find.
    @Test func aKeywordWithAHashOnlyFindsTags() {
        var settings = RestSettings()
        settings.keywords = ["#climb"]
        let schedule = ClimbingSchedule(settings: settings, calendar: stockholm)
        var meeting = event("Climbing app meeting", "2026-12-22 12:00", "2026-12-22 13:00")
        #expect(!schedule.isClimbing(meeting))
        meeting.notes = "#climbing"
        #expect(schedule.isClimbing(meeting))
        #expect(schedule.isClimbing(event("Training #climbing", "2026-12-22 18:00", "2026-12-22 20:00")))
    }

    @Test(arguments: [
        (1, "2026-12-22 21:00"), (24, "2026-12-23 20:00"), (36, "2026-12-24 08:00"), (72, "2026-12-25 20:00"),
    ])
    func theRestLastsAsLongAsYouChose(hours: Int, end: String) {
        var settings = RestSettings()
        settings.restHours = hours
        let schedule = ClimbingSchedule(settings: settings, calendar: stockholm)
        let period = schedule.period(after: event("Climbing", "2026-12-22 18:00", "2026-12-22 20:00"))
        #expect(period.start == date("2026-12-22 20:00"))
        #expect(period.end == date(end))
        #expect(schedule.period(from: date("2026-12-22 20:00")).end == date(end))
    }

    /// Calendars differ on whether an all-day event ends at 23:59:59 or at the next midnight.
    @Test(arguments: [date("2026-12-23 00:00"), date("2026-12-23 00:00").addingTimeInterval(-1)])
    func aClimbingDayMakesTheNextDayAPasswordDay(end: Date) {
        let climbingDay = CalendarEvent(
            title: "Climbing day", start: date("2026-12-22 00:00"), end: end, isAllDay: true)
        let period = schedule.period(after: climbingDay)
        #expect(period.start == date("2026-12-23 00:00"))
        #expect(period.end == date("2026-12-24 00:00"))
    }

    @Test func aTripCountsEveryDayItCovers() {
        let allDay = event("Climbing trip", "2026-12-18 00:00", "2026-12-21 00:00", allDay: true)
        #expect(schedule.period(after: allDay).start == date("2026-12-19 00:00"))
        #expect(schedule.period(after: allDay).end == date("2026-12-22 00:00"))

        let withTimes = event("Climbing trip", "2026-12-19 09:00", "2026-12-20 17:00")
        #expect(schedule.period(after: withTimes).start == date("2026-12-20 00:00"))
        #expect(schedule.period(after: withTimes).end == date("2026-12-21 17:00"))
    }

    /// Clocks go forward on Sunday 29 March 2026, so there are only 23 hours between these two.
    @Test func aDayEndsAtTheSameTimeWhenTheClocksChange() {
        let period = schedule.period(after: event("Climbing", "2026-03-28 18:00", "2026-03-28 20:00"))
        #expect(period.end == date("2026-03-29 20:00"))
    }
}
