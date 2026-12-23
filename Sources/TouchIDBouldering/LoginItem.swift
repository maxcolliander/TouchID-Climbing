import Foundation
import ServiceManagement

/// Opens the app at login. On from the start, since it can't switch anything while it isn't running.
@MainActor
enum LoginItem {
    static var isEnabled: Bool { SMAppService.mainApp.status == .enabled }

    static func set(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            NSLog("Couldn't change Open at Login: \(error.localizedDescription)")
        }
    }

    static func addOnFirstLaunch() {
        let key = "addedLoginItem"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        set(true)
        UserDefaults.standard.set(true, forKey: key)
    }

    static func remove() -> Int32 {
        if isEnabled { set(false) }
        return isEnabled ? 1 : 0
    }
}
