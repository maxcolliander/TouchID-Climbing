import Foundation
import Testing

@testable import ClimbingCore

/// Stands in for the real switch, and remembers every change.
final class FakeTouchID: TouchIDControlling {
    var on = true
    var changes: [Bool] = []
    var failure: TouchIDSwitchError?

    func isOn() throws -> Bool { on }

    func set(on: Bool) throws {
        if let failure { throw failure }
        self.on = on
        changes.append(on)
    }
}

/// Keeps settings in memory, so the tests leave no preference files on the Mac.
final class InMemoryDefaults: UserDefaults, @unchecked Sendable {
    private var values: [String: Any] = [:]

    override func object(forKey key: String) -> Any? { values[key] }
    override func bool(forKey key: String) -> Bool { values[key] as? Bool ?? false }
    override func stringArray(forKey key: String) -> [String]? { values[key] as? [String] }
    override func set(_ value: Any?, forKey key: String) { values[key] = value }
    override func set(_ value: Bool, forKey key: String) { values[key] = value }
    override func set(_ value: Int, forKey key: String) { values[key] = value }
    override func removeObject(forKey key: String) { values[key] = nil }
}

@MainActor
final class ClimbingEngineTests {
    let touchID = FakeTouchID()
    let defaults = InMemoryDefaults()
    var events: [CalendarEvent]? = []
    lazy var engine = ClimbingEngine(touchID: touchID, defaults: defaults, calendar: stockholm) { [unowned self] in events }

    @discardableResult
    func refresh(_ time: String) -> ClimbingEngine.Status {
        engine.refresh(now: date(time))
    }

    @Test func usesThePasswordTheDayAfterClimbing() {
        events = [event("Climbing", "2026-12-22 18:00", "2026-12-22 20:00")]

        #expect(refresh("2026-12-22 19:00").touchIDIsOn)
        #expect(!refresh("2026-12-22 20:00").touchIDIsOn)
        #expect(!refresh("2026-12-23 08:00").touchIDIsOn)
        #expect(!refresh("2026-12-23 19:59").touchIDIsOn)
        #expect(refresh("2026-12-23 20:00").touchIDIsOn)
        #expect(touchID.changes == [false, true])
    }

    @Test func leavesTouchIDAloneWithoutClimbing() {
        events = [event("Dentist", "2026-12-22 18:00", "2026-12-22 20:00")]
        for time in ["2026-12-22 21:00", "2026-12-23 08:00", "2026-12-24 08:00"] {
            #expect(refresh(time).touchIDIsOn)
        }
        #expect(touchID.changes.isEmpty)
    }

    @Test func staysOnThePasswordBetweenClimbingDaysInARow() {
        events = [
            event("Climbing", "2026-12-22 18:00", "2026-12-22 20:00"),
            event("Bouldering", "2026-12-23 18:00", "2026-12-23 20:00"),
        ]
        #expect(refresh("2026-12-23 12:00").current?.climb == "Climbing")
        #expect(refresh("2026-12-23 20:00").current?.climb == "Bouldering")
        #expect(!refresh("2026-12-24 12:00").touchIDIsOn)
        #expect(refresh("2026-12-24 20:00").touchIDIsOn)
        #expect(touchID.changes == [false, true])
    }

    @Test func staysOffIfYouSwitchedTouchIDOffYourself() {
        touchID.on = false
        events = [event("Climbing", "2026-12-22 18:00", "2026-12-22 20:00")]
        refresh("2026-12-23 08:00")
        #expect(!refresh("2026-12-24 08:00").touchIDIsOn)
        #expect(touchID.changes.isEmpty)
    }

    @Test func choosingTouchIDLastsUntilTheNextClimb() {
        events = [
            event("Climbing", "2026-12-22 18:00", "2026-12-22 20:00"),
            event("Climbing", "2026-12-23 18:00", "2026-12-23 20:00"),
        ]
        refresh("2026-12-23 08:00")
        engine.chooseTouchID(now: date("2026-12-23 08:01"))
        #expect(refresh("2026-12-23 08:01").touchIDIsOn)
        #expect(refresh("2026-12-23 17:00").touchIDIsOn)
        #expect(!refresh("2026-12-23 20:00").touchIDIsOn)
    }

    @Test func choosingThePasswordLastsAsLongAsAfterAClimb() {
        engine.choosePassword(now: date("2026-12-22 21:00"))
        #expect(!refresh("2026-12-22 21:00").touchIDIsOn)
        #expect(!refresh("2026-12-23 20:59").touchIDIsOn)
        #expect(refresh("2026-12-23 21:00").touchIDIsOn)
    }

    @Test func choosingTouchIDSwitchesItOnEvenIfSomethingElseSwitchedItOff() {
        touchID.on = false
        engine.chooseTouchID(now: date("2026-12-22 21:00"))
        #expect(refresh("2026-12-22 21:00").touchIDIsOn)
    }

    @Test func losingCalendarAccessBringsTouchIDBack() {
        events = [event("Climbing", "2026-12-22 18:00", "2026-12-22 20:00")]
        #expect(!refresh("2026-12-23 08:00").touchIDIsOn)
        events = nil
        let status = refresh("2026-12-23 09:00")
        #expect(status.touchIDIsOn)
        #expect(status.problem == .noCalendarAccess)
        #expect(status.nextCheck == date("2026-12-23 09:01"))
    }

    @Test func triesAgainSoonWhenSwitchingFails() {
        events = [event("Climbing", "2026-12-22 18:00", "2026-12-22 20:00")]
        touchID.failure = TouchIDSwitchError("sudo: a password is required")
        let failed = refresh("2026-12-23 08:00")
        #expect(failed.touchIDIsOn)
        #expect(failed.problem == .cannotSwitch(reason: "sudo: a password is required"))
        #expect(failed.nextCheck == date("2026-12-23 08:05"))

        touchID.failure = nil
        #expect(!refresh("2026-12-23 08:05").touchIDIsOn)
    }

    @Test func bringsTouchIDBackLaterWhenThatFailsAtFirst() {
        events = [event("Climbing", "2026-12-22 18:00", "2026-12-22 20:00")]
        refresh("2026-12-23 08:00")
        touchID.failure = TouchIDSwitchError("sudo: a password is required")
        #expect(!refresh("2026-12-23 20:00").touchIDIsOn)
        touchID.failure = nil
        #expect(refresh("2026-12-23 20:05").touchIDIsOn)
    }

    @Test func quittingBringsTouchIDBack() throws {
        events = [event("Climbing", "2026-12-22 18:00", "2026-12-22 20:00")]
        refresh("2026-12-23 08:00")
        try engine.restoreTouchID()
        #expect(touchID.on)
    }

    @Test func checksAgainWhenSomethingIsDueToChange() {
        events = [event("Climbing", "2026-12-22 18:00", "2026-12-22 20:00")]
        #expect(refresh("2026-12-20 12:00").nextCheck == date("2026-12-21 00:00"))
        #expect(refresh("2026-12-22 12:00").nextCheck == date("2026-12-22 20:00"))
        #expect(refresh("2026-12-22 21:00").nextCheck == date("2026-12-23 00:00"))
        #expect(refresh("2026-12-23 08:00").nextCheck == date("2026-12-23 20:00"))
    }

    /// With two days of rest, a climb that ended yesterday counts now, and one tomorrow doesn't until it ends.
    @Test func restsAfterTheClimbAndNotBeforeIt() {
        engine.settings.restHours = 48
        events = [event("Evening climb", "2026-12-22 17:00", "2026-12-22 19:00")]
        let resting = refresh("2026-12-23 16:00")
        #expect(!resting.touchIDIsOn)
        #expect(resting.current?.end == date("2026-12-24 19:00"))

        events = [event("Evening climb", "2026-12-24 17:00", "2026-12-24 19:00")]
        #expect(refresh("2026-12-23 16:00").touchIDIsOn)
        #expect(refresh("2026-12-24 18:59").touchIDIsOn)
        #expect(!refresh("2026-12-24 19:00").touchIDIsOn)
    }

    @Test func aLongerOrShorterRestCountsRightAway() {
        events = [event("Climbing", "2026-12-22 18:00", "2026-12-22 20:00")]
        #expect(refresh("2026-12-23 21:00").touchIDIsOn)
        engine.settings.restHours = 26
        #expect(!refresh("2026-12-23 21:01").touchIDIsOn)
        engine.settings.restHours = 25
        #expect(refresh("2026-12-23 21:02").touchIDIsOn)
    }

    @Test func removingTheKeywordBringsTouchIDBack() {
        events = [event("Climbing", "2026-12-22 18:00", "2026-12-22 20:00")]
        #expect(!refresh("2026-12-23 08:00").touchIDIsOn)
        engine.settings.keywords = []
        #expect(refresh("2026-12-23 08:01").touchIDIsOn)
        #expect(engine.settings.keywords.isEmpty)
    }

    @Test func remembersOnlyTheSettingsYouChanged() {
        #expect(engine.settings == RestSettings())
        engine.settings.restHours = 36
        #expect(defaults.object(forKey: "restHours") as? Int == 36)
        #expect(defaults.object(forKey: "keywords") == nil)
    }

    @Test(arguments: [(0, 1), (999, 72)])
    func keepsTheRestWithinItsLimits(stored: Int, used: Int) {
        defaults.set(stored, forKey: "restHours")
        #expect(engine.settings.restHours == used)
    }

    @Test func usesYourOwnKeywords() {
        engine.settings.keywords = ["kilter"]
        events = [
            event("Climbing", "2026-12-20 18:00", "2026-12-20 20:00"),
            event("Kilter board", "2026-12-22 18:00", "2026-12-22 20:00"),
        ]
        #expect(refresh("2026-12-21 08:00").touchIDIsOn)
        #expect(!refresh("2026-12-23 08:00").touchIDIsOn)
    }
}
