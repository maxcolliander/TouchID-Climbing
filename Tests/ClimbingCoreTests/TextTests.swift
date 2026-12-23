import Foundation
import Testing

@testable import ClimbingCore

struct TextTests {
    let climb = PasswordPeriod(start: date("2026-12-22 20:00"), end: date("2026-12-23 20:00"), climb: "Bouldering")

    func text(
        on: Bool = true, current: PasswordPeriod? = nil, next: PasswordPeriod? = nil,
        problem: ClimbingEngine.Problem? = nil, at now: String
    ) -> MenuText {
        let status = ClimbingEngine.Status(
            touchIDIsOn: on, current: current, next: next, problem: problem, nextCheck: .distantFuture)
        return MenuText(status, now: date(now), calendar: stockholm, locale: Locale(identifier: "en_SE"))
    }

    @Test func saysWhenThePasswordStarts() {
        let text = text(next: climb, at: "2026-12-21 12:00")
        #expect(text.headline == "Touch ID is on")
        #expect(text.detail.hasPrefix("Password only from Tue"))
        #expect(text.detail.contains("20:00"))
        #expect(text.detail.hasSuffix("after “Bouldering”"))
        #expect(text.toggle == "Switch to Password Now")
    }

    @Test func saysHowLongThePasswordLasts() {
        let evening = text(on: false, current: climb, at: "2026-12-22 21:00")
        #expect(evening.headline == "Password only")
        #expect(evening.detail == "Resting after “Bouldering” until tomorrow at 20:00")
        #expect(evening.toggle == "Switch Back to Touch ID")
        #expect(text(on: false, current: climb, at: "2026-12-23 08:00").detail == "Resting after “Bouldering” until 20:00")

        let long = PasswordPeriod(start: date("2026-12-22 20:00"), end: date("2026-12-25 08:00"), climb: "Bouldering")
        let detail = text(on: false, current: long, at: "2026-12-22 21:00").detail
        #expect(detail.hasPrefix("Resting after “Bouldering” until Fri") && detail.contains("25 Dec at 08:00"))
    }

    @Test func saysWhichDayIsTheLastWhenItEndsAtMidnight() {
        let trip = PasswordPeriod(start: date("2026-12-19 00:00"), end: date("2026-12-22 00:00"), climb: "Trip")
        let detail = text(on: false, current: trip, at: "2026-12-19 08:00").detail
        #expect(detail.hasPrefix("Resting after “Trip” until the end of Mon") && detail.contains("21 Dec"))
        #expect(text(on: false, current: trip, at: "2026-12-20 08:00").detail == "Resting after “Trip” until the end of tomorrow")
        #expect(text(on: false, current: trip, at: "2026-12-21 08:00").detail == "Resting after “Trip” until midnight")
    }

    @Test func saysWhenYouSwitchedItOnYourself() {
        let yours = PasswordPeriod(start: date("2026-12-22 21:00"), end: date("2026-12-23 21:00"), climb: nil)
        #expect(text(on: false, current: yours, at: "2026-12-23 08:00").detail == "Until 21:00. You switched this on.")
    }

    @Test func saysWhatIsWrong() {
        #expect(text(problem: .noCalendarAccess, at: "2026-12-22 12:00").detail == "No access to your calendar")
        let failed = text(current: climb, problem: .cannotSwitch(reason: "sudo: a password is required"), at: "2026-12-23 08:00")
        #expect(failed.headline == "Can’t switch Touch ID. Run install.sh again.")
        #expect(failed.symbol == "exclamationmark.triangle")
    }

    /// Real output from `bioutil -r -s` on macOS 27.2, and the same with unlocking off.
    @Test func readsBioutil() {
        let on = """
            System Touch ID configuration:
            \tBiometrics functionality: 1
            \tBiometrics for unlock: 1
            \tBiometric timeout (in seconds): 172800
            Operation performed successfully.
            """
        #expect(TouchIDSwitch.isOn(in: on) == true)
        #expect(TouchIDSwitch.isOn(in: on.replacing("for unlock: 1", with: "for unlock: 0")) == false)
        #expect(TouchIDSwitch.isOn(in: on.replacing("Biometrics", with: "Touch ID")) == true)
        #expect(TouchIDSwitch.isOn(in: "Unable to perform the operation") == nil)
        #expect(TouchIDSwitch.fingerprintCount(in: "User 501:\t1 biometric template(s)") == 1)
        #expect(TouchIDSwitch.fingerprintCount(in: "User 501:\t0 biometric template(s)") == 0)
        #expect(TouchIDSwitch.fingerprintCount(in: "Unable to perform the operation") == nil)
    }
}
