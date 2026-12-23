import BoulderingCore
import SwiftUI

@main
enum Main {
    static func main() {
        // For install.sh and uninstall.sh. Without arguments, it's the menu bar app.
        switch CommandLine.arguments.dropFirst().first {
        case "--check": exit(SwitchCheck.run())
        case "--remove-login-item": exit(LoginItem.remove())
        default: BoulderingApp.main()
        }
    }
}

struct BoulderingApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        MenuBarExtra {
            MenuContent(model: model)
        } label: {
            let text = MenuText(model.status)
            Image(systemName: text.symbol)
                .accessibilityLabel(text.headline)
        }
    }
}

struct MenuContent: View {
    let model: AppModel

    var body: some View {
        let text = MenuText(model.status)
        Text(text.headline)
        Text(text.detail)
        if model.status.problem == .noCalendarAccess {
            Button("Allow Calendar Access…") { model.openCalendarSettings() }
        }
        Divider()
        Button(text.toggle) { model.toggle() }
        Divider()
        Toggle("Open at Login", isOn: Binding(get: { model.opensAtLogin }, set: { model.setOpensAtLogin($0) }))
        Button(model.status.touchIDIsOn ? "Quit" : "Quit and Switch Back to Touch ID") { model.quit() }
    }
}
