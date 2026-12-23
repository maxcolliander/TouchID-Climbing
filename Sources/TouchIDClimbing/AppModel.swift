import AppKit
import ClimbingCore
import EventKit
import Observation

/// Runs the engine whenever the answer could have changed, and holds what the panel shows.
@MainActor
@Observable
final class AppModel {
    private(set) var status: ClimbingEngine.Status
    private(set) var settings: RestSettings
    /// What you've typed in the panel but not added yet.
    var draft = ""
    private(set) var opensAtLogin = LoginItem.isEnabled

    private let engine: ClimbingEngine
    @ObservationIgnored private var timer: (any DispatchSourceTimer)?
    @ObservationIgnored private var activity: (any NSObjectProtocol)?

    init() {
        let reader = CalendarReader()
        engine = ClimbingEngine(touchID: TouchIDSwitch(), events: reader.events)
        settings = engine.settings
        status = engine.refresh()

        // Without this, App Nap could delay the switch when a session ends or the Mac wakes.
        activity = ProcessInfo.processInfo.beginActivity(
            options: .userInitiatedAllowingIdleSystemSleep, reason: "Switching Touch ID on time")
        LoginItem.addOnFirstLaunch()
        opensAtLogin = LoginItem.isEnabled
        observeChanges()
        refresh(at: status.nextCheck)

        Task {
            await reader.requestAccess()
            refresh()
        }
    }

    func toggle() {
        if status.touchIDIsOn { engine.choosePassword() } else { engine.chooseTouchID() }
        refresh()
    }

    func change(_ change: (inout RestSettings) -> Void) {
        change(&settings)
        engine.settings = settings
        refresh()
    }

    func setOpensAtLogin(_ on: Bool) {
        LoginItem.set(on)
        opensAtLogin = LoginItem.isEnabled
    }

    func openCalendarSettings() {
        NSWorkspace.shared.open(
            URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars")!)
    }

    /// Never leaves you without Touch ID and without the app that would bring it back.
    func quit() {
        do {
            try engine.restoreTouchID()
            NSApp.terminate(nil)
        } catch {
            refresh()
        }
    }

    private func refresh() {
        status = engine.refresh()
        refresh(at: status.nextCheck)
    }

    private func refresh(at date: Date) {
        timer?.cancel()
        let timer = DispatchSource.makeTimerSource(queue: .main)
        // Wall-clock time keeps running while the Mac sleeps, so a midnight it slept through counts on waking.
        timer.schedule(wallDeadline: .now() + max(0, date.timeIntervalSinceNow))
        timer.setEventHandler { [weak self] in
            MainActor.assumeIsolated { self?.refresh() }
        }
        timer.resume()
        self.timer = timer
    }

    private func observeChanges() {
        func observe(_ center: NotificationCenter, _ name: Notification.Name, _ action: @escaping @MainActor () -> Void) {
            center.addObserver(forName: name, object: nil, queue: .main) { _ in
                MainActor.assumeIsolated { action() }
            }
        }
        let workspace = NSWorkspace.shared.notificationCenter
        observe(workspace, NSWorkspace.didWakeNotification) { [weak self] in self?.refresh() }
        observe(workspace, NSWorkspace.screensDidWakeNotification) { [weak self] in self?.refresh() }
        observe(.default, .NSSystemClockDidChange) { [weak self] in self?.refresh() }
        observe(.default, .NSSystemTimeZoneDidChange) { [weak self] in self?.refresh() }
        // A calendar sync sends many of these in a row, so wait for it to settle.
        observe(.default, .EKEventStoreChanged) { [weak self] in self?.refresh(at: .now.addingTimeInterval(1)) }
    }
}
