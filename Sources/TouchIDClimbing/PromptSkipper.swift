import AppKit
import ApplicationServices
import ClimbingCore
import os

/// Presses "Use Password…" in Touch ID prompts as soon as they open, so that you can type your password right away.
///
/// This needs the Accessibility permission. Passkeys and Safari's Touch ID bubble have no such button.
final class PromptSkipper: @unchecked Sendable {
    /// Apps where the prompt is a whole window, or takes over a window that was already open.
    private static let wholeWindow: Set<String> = [
        "com.apple.LocalAuthentication.UIAgent", "com.apple.Passwords", "com.apple.Passwords.MenuBarExtra",
    ]
    private static let log = Logger(subsystem: Bundle.main.bundleIdentifier ?? "PromptSkipper", category: "prompts")

    // Everything below is only used on this queue, which also keeps a slow app from holding up the panel.
    private let queue = DispatchQueue(label: "PromptSkipper", qos: .userInteractive)
    private let ownApp: pid_t?
    private var timer: (any DispatchSourceTimer)?
    private var looks = 0
    /// The windows on screen, and in which look each one first turned up.
    private var windows: [CGWindowID: (app: pid_t, since: Int)] = [:]
    private var lastPress: (button: AXUIElement, look: Int)?

    static var isAllowed: Bool { AXIsProcessTrusted() }

    /// Shows macOS's own request, with a button that opens the right page in System Settings.
    static func askForPermission() {
        _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
    }

    /// - Parameter ownApp: the app to leave alone, which is this one unless a test says otherwise.
    init(ignoring ownApp: pid_t? = getpid()) {
        self.ownApp = ownApp
        // An app that doesn't answer holds this up for a quarter of a second at most.
        AXUIElementSetMessagingTimeout(AXUIElementCreateSystemWide(), 0.25)
    }

    func set(on: Bool) {
        queue.async { [self] in
            guard on != (timer != nil) else { return }
            timer?.cancel()
            timer = nil
            guard on else { return }
            (windows, looks) = ([:], 0)
            let timer = DispatchSource.makeTimerSource(queue: queue)
            timer.schedule(deadline: .now(), repeating: .milliseconds(200), leeway: .milliseconds(20))
            timer.setEventHandler { [weak self] in self?.look() }
            timer.resume()
            self.timer = timer
        }
    }

    private func look() {
        looks += 1
        let onScreen = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[String: Any]] ?? []
        var current: [CGWindowID: (app: pid_t, since: Int)] = [:]
        for window in onScreen {
            guard let id = window[kCGWindowNumber as String] as? CGWindowID,
                let app = window[kCGWindowOwnerPID as String] as? pid_t, app != ownApp
            else { continue }
            current[id] = windows[id] ?? (app, looks)
        }
        windows = current

        // A new prompt is a new window, and takes a moment to fill. Whole-window prompts can turn up at any time.
        let newest = Dictionary(windows.values.map { ($0.app, $0.since) }, uniquingKeysWith: max)
        for (app, since) in newest {
            let isNew = since > 1 && looks - since < 10
            let isWholeWindow = Self.wholeWindow.contains(
                NSRunningApplication(processIdentifier: app)?.bundleIdentifier ?? "")
            guard isNew || isWholeWindow, let button = Self.passwordButton(in: app, wholeWindow: isWholeWindow) else { continue }
            press(button, in: app)
        }
    }

    /// Looks through an app's windows, or only through the sheets on them.
    static func passwordButton(in app: pid_t, wholeWindow: Bool) -> AXUIElement? {
        let windows = AXPart(AXUIElementCreateApplication(app)).children.filter { $0.role == "AXWindow" }
        let places = wholeWindow ? windows : windows.flatMap { $0.children.filter { $0.role == "AXSheet" } }
        return places.lazy.compactMap { PasswordButton.find(in: $0) }.first?.element
    }

    private func press(_ button: AXUIElement, in app: pid_t) {
        // Gives the prompt a second to switch, instead of pressing again.
        if let lastPress, CFEqual(lastPress.button, button), looks - lastPress.look < 5 { return }
        lastPress = (button, looks)
        let result = AXUIElementPerformAction(button, kAXPressAction as CFString)
        let name = NSRunningApplication(processIdentifier: app)?.bundleIdentifier ?? "\(app)"
        Self.log.notice("Skipped a Touch ID prompt in \(name, privacy: .public), result \(result.rawValue)")
    }
}

/// One part of another app's window, read in a single request.
struct AXPart: ScreenElement {
    let element: AXUIElement
    let role: String
    let identifier: String
    let label: String
    private let childElements: [AXUIElement]

    init(_ element: AXUIElement) {
        self.element = element
        let names = [kAXRoleAttribute, kAXIdentifierAttribute, kAXTitleAttribute, kAXDescriptionAttribute, kAXChildrenAttribute]
        var values: CFArray?
        AXUIElementCopyMultipleAttributeValues(element, names as CFArray, [], &values)
        // An attribute that is missing or can't be read comes back as an error value, not as text or a list.
        let found = values as? [Any] ?? []
        func text(_ index: Int) -> String { found.indices.contains(index) ? found[index] as? String ?? "" : "" }
        role = text(0)
        identifier = text(1)
        label = text(2).isEmpty ? text(3) : text(2)
        childElements = found.indices.contains(4) ? found[4] as? [AXUIElement] ?? [] : []
    }

    var children: [AXPart] { childElements.map(AXPart.init) }
}
