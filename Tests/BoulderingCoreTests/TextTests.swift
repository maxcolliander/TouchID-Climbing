import Foundation
import Testing

@testable import BoulderingCore

struct TextTests {
    let climb = PasswordPeriod(start: date("2026-12-22 20:00"), end: date("2026-12-24 00:00"), climb: "Bouldering")

    func text(
        on: Bool = true, current: PasswordPeriod? = nil, next: PasswordPeriod? = nil,
        problem: BoulderingEngine.Problem? = nil, at now: String
    ) -> MenuText {
        let status = BoulderingEngine.Status(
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
        #expect(text(on: false, current: climb, at: "2026-12-22 21:00").headline == "Password only through tomorrow")
        #expect(text(on: false, current: climb, at: "2026-12-23 08:00").headline == "Password only for the rest of today")
        #expect(text(on: false, current: climb, at: "2026-12-23 08:00").detail == "After “Bouldering”")
        #expect(text(on: false, current: climb, at: "2026-12-23 08:00").toggle == "Switch Back to Touch ID")

        let trip = PasswordPeriod(start: date("2026-12-19 00:00"), end: date("2026-12-22 00:00"), climb: "Trip")
        #expect(text(on: false, current: trip, at: "2026-12-19 08:00").headline == "Password only through Monday")
    }

    @Test func saysWhatIsWrong() {
        #expect(text(problem: .noCalendarAccess, at: "2026-12-22 12:00").detail == "No access to your calendar")
        let failed = text(current: climb, problem: .cannotSwitch(reason: "sudo: a password is required"), at: "2026-12-23 08:00")
        #expect(failed.headline == "Can’t switch Touch ID. Run install.sh again.")
        #expect(failed.symbol == "exclamationmark.triangle")
    }

    /// Real output from `bioutil -r -s` on macOS 27.2, and the same with the first setting off.
    @Test func readsBioutil() {
        let on = """
            System Touch ID configuration:
            \tBiometrics functionality: 1
            \tBiometrics for unlock: 1
            \tBiometric timeout (in seconds): 172800
            Operation performed successfully.
            """
        #expect(TouchIDSwitch.isOn(in: on) == true)
        #expect(TouchIDSwitch.isOn(in: on.replacing("functionality: 1", with: "functionality: 0")) == false)
        #expect(TouchIDSwitch.isOn(in: "Unable to perform the operation") == nil)
    }
}
