import Testing

@testable import ClimbingCore

struct PasswordButtonTests {
    struct Part: ScreenElement, Equatable {
        var role = "AXGroup", identifier = "", label = "", children: [Part] = []

        static func button(_ label: String, _ identifier: String = "") -> Part {
            Part(role: "AXButton", identifier: identifier, label: label)
        }
        static let touchID = Part(role: "AXImage", identifier: "touchid")
    }

    func window(_ parts: Part...) -> Part { Part(role: "AXWindow", children: [Part(children: parts)]) }

    @Test(arguments: ["Use Password…", "Använd lösenord…"])
    func knowsAppleTextInOtherLanguages(title: String) {
        #expect(PasswordButton.titles.contains(title))
    }

    /// The Passwords app's unlock screen on macOS 27.2, read from Apple's own view.
    @Test func findsItOnTheUnlockScreen() {
        let screen = window(
            Part(role: "AXImage", identifier: "lock.fill", label: "Lås"), .touchID, Part(role: "AXStaticText"),
            .button("Använd lösenord…"))
        #expect(PasswordButton.find(in: screen)?.label == "Använd lösenord…")
    }

    /// Safari's password sheet on macOS 27.2, read from Apple's own view.
    @Test func findsItOnASheet() {
        let sheet = window(Part(role: "AXImage", identifier: "lock.fill"), .button("Use Password…"), .button("Cancel"))
        #expect(PasswordButton.find(in: sheet)?.label == "Use Password…")
    }

    @Test func findsItByItsInternalName() {
        let sheet = window(.button("Avbryt"), .button("Enter Master Password", PasswordButton.identifier))
        #expect(PasswordButton.find(in: sheet)?.label == "Enter Master Password")
    }

    /// With the password field open, the remaining buttons submit or cancel it.
    @Test func neverPressesOKOrCancel() {
        #expect(PasswordButton.find(in: window(.touchID, .button("OK"), .button("Cancel"))) == nil)
        #expect(PasswordButton.find(in: window(.touchID)) == nil)
    }

    @Test func ignoresTheSameTextElsewhere() {
        #expect(PasswordButton.find(in: window(.button("Use Password…"))) == nil)
        let choice = window(.button("Use Password…"), .button("Use Recovery Key…"), .button("Cancel"))
        #expect(PasswordButton.find(in: choice) == nil)
        let page = Part(role: "AXWebArea", children: [.touchID, .button("Use Password…")])
        #expect(PasswordButton.find(in: window(page)) == nil)
    }

    @Test func givesUpInALargeWindow() {
        let rows = Array(repeating: Part(children: [Part()]), count: 500)
        let prompt = Part(children: [.touchID, .button("Use Password…")])
        #expect(PasswordButton.find(in: Part(children: rows + [prompt])) == nil)
    }
}
