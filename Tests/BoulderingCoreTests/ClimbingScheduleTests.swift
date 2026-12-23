import Foundation
import Testing

@testable import BoulderingCore

struct ClimbingScheduleTests {
    let schedule = ClimbingSchedule(calendar: stockholm)

    @Test(arguments: [
        "Climbing with Sam", "BOULDERING", "Bouldring", "Climbing day", "Klättring", "Klätterdag", "Inomhusklättring",
        "klattring",
    ])
    func findsClimbingInTheTitle(title: String) {
        #expect(schedule.isClimbing(event(title, "2026-12-22 18:00", "2026-12-22 20:00")))
    }

    @Test(arguments: ["Dentist", "Climate lecture", "Standup", "Klä granen", ""])
    func ignoresOtherEvents(title: String) {
        #expect(!schedule.isClimbing(event(title, "2026-12-22 18:00", "2026-12-22 20:00")))
    }

    @Test func findsClimbingInTheLocationAndCalendarName() {
        var session = event("With Sam", "2026-12-22 18:00", "2026-12-22 20:00")
        session.location = "Klättercentret"
        #expect(schedule.isClimbing(session))
        session.location = ""
        session.calendarName = "Climbing"
        #expect(schedule.isClimbing(session))
    }

    @Test(arguments: [
        "#climbing", "#Klättring", "Bring shoes #boulder, and tape", "Bring shoes\n#climb-outdoors", "(#climbing)",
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

    @Test func aTagInTheTitleCountsToo() {
        #expect(schedule.isClimbing(event("Training with Sam #climbing", "2026-12-22 18:00", "2026-12-22 20:00")))
    }

    @Test func anEveningSessionLastsThroughTheNextDay() {
        let period = schedule.period(after: event("Climbing", "2026-12-22 18:00", "2026-12-22 20:00"))
        #expect(period.start == date("2026-12-22 20:00"))
        #expect(period.end == date("2026-12-24 00:00"))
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
        #expect(schedule.period(after: withTimes).end == date("2026-12-22 00:00"))
    }

    @Test func aSessionPastMidnightCountsForTheDayItStarted() {
        let period = schedule.period(after: event("Climbing", "2026-12-22 22:00", "2026-12-23 00:30"))
        #expect(period.start == date("2026-12-23 00:30"))
        #expect(period.end == date("2026-12-24 00:00"))
    }

    /// Clocks go forward on Sunday 29 March 2026, so the day after this session has 23 hours.
    @Test func theNextDayEndsAtMidnightWhenTheClocksChange() {
        let period = schedule.period(after: event("Climbing", "2026-03-28 18:00", "2026-03-28 20:00"))
        #expect(period.end == date("2026-03-30 00:00"))
    }
}
