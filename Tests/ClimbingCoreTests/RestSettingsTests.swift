import Testing

@testable import ClimbingCore

struct RestSettingsTests {
    @Test(arguments: [
        ("kilter", ["climb", "kilter"]),
        ("  kilter board ", ["climb", "kilter board"]),
        ("kilter, #moon,, ", ["climb", "kilter", "#moon"]),
        ("Climb", ["climb"]),
        ("kilter, Kilter", ["climb", "kilter"]),
        ("#climb", ["climb", "#climb"]),
        ("#", ["climb"]),
        ("", ["climb"]),
    ])
    func addsWhatYouTyped(text: String, expected: [String]) {
        var settings = RestSettings()
        settings.keywords = ["climb"]
        settings.addKeywords(text)
        #expect(settings.keywords == expected)
    }
}
