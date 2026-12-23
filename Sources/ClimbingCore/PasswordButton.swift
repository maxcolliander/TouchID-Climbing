import Foundation

/// A part of a window, the way VoiceOver and other accessibility tools see it.
public protocol ScreenElement {
    var role: String { get }
    var identifier: String { get }
    /// The text on a button.
    var label: String { get }
    var children: [Self] { get }
}

/// The button in macOS's own Touch ID prompts that brings up the password field.
public enum PasswordButton {
    static let identifier = "com.apple.localauthentication.ax.authentication.button.fallback"

    /// "Use Password…" and "Cancel" in every language, from macOS's own translations.
    static let titles = wording("BUTTON_USE_PASSWORD", "SHEET_AUTH_USE_PWD", "USE_PASSWORD")
    static let cancelTitles = wording("BUTTON_CANCEL", "SHEET_AUTH_CANCEL", "CANCEL")

    /// Looks for Apple's button, next to either the Touch ID symbol or nothing but "Cancel".
    ///
    /// Never settles for another button: once the password field is there, the remaining one submits it.
    /// Leaves web pages out, and gives up after `limit` parts, so that a large window can't keep the app busy.
    public static func find<Element: ScreenElement>(in window: Element, limit: Int = 300) -> Element? {
        var queue = [window]
        var next = 0
        while next < queue.count, next < limit {
            let children = queue[next].children
            next += 1
            let buttons = children.filter { $0.role == "AXButton" }
            if let button = buttons.first(where: { $0.identifier == identifier }) { return button }
            if let button = buttons.first(where: { titles.contains($0.label) }) {
                let others = buttons.filter { !titles.contains($0.label) }
                let offersOnlyCancel = !others.isEmpty && others.allSatisfy { cancelTitles.contains($0.label) }
                if offersOnlyCancel || children.contains(where: { $0.identifier == "touchid" }) { return button }
            }
            queue += children.filter { $0.role != "AXWebArea" }
        }
        return nil
    }

    private static func wording(_ embedded: String, _ sheet: String, _ popUp: String) -> Set<String> {
        let frameworks = "/System/Library/PrivateFrameworks"
        let agent = "/System/Library/Frameworks/LocalAuthentication.framework/Support/coreautha.bundle"
        let sources = [
            ("\(frameworks)/LocalAuthenticationCoreUI.framework/Resources/Localizable-Catalogue.loctable", embedded),
            ("\(frameworks)/LocalAuthenticationUI.framework/Resources/Localizable.loctable", sheet),
            ("\(agent)/Contents/Resources/UIAgent.loctable", popUp),
        ]
        return Set(sources.flatMap { path, key in
            let languages = NSDictionary(contentsOfFile: path) as? [String: Any] ?? [:]
            return languages.values.compactMap { ($0 as? [String: Any])?[key] as? String }
        })
    }
}
