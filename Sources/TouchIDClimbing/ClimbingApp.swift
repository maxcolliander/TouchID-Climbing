import ClimbingCore
import SwiftUI

@main
enum Main {
    static func main() {
        // For install.sh and uninstall.sh. Without arguments, it's the menu bar app.
        switch CommandLine.arguments.dropFirst().first {
        case "--preflight": exit(SwitchCheck.preflight())
        case "--check": exit(SwitchCheck.run())
        case "--remove-login-item": exit(LoginItem.remove())
        default: ClimbingApp.main()
        }
    }
}

struct ClimbingApp: App {
    // Not @State, here or in the panel: building that takes all of Xcode, not just the command line tools.
    private static let model = AppModel()

    var body: some Scene {
        MenuBarExtra {
            Panel(model: Self.model)
        } label: {
            let text = MenuText(Self.model.status)
            Image(systemName: text.symbol)
                .accessibilityLabel(text.headline)
        }
        .menuBarExtraStyle(.window)
        // Without this, the panel grows with its content but never shrinks back.
        .windowResizability(.contentSize)
    }
}
