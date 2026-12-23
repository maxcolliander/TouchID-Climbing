import Foundation

/// Reads and changes the Mac's Touch ID setting.
public protocol TouchIDControlling {
    func isOn() throws -> Bool
    func set(on: Bool) throws
}

/// Decides whether the Mac should ask for the password right now, and switches Touch ID to match.
@MainActor
public final class ClimbingEngine {
    public struct Status: Equatable, Sendable {
        public var touchIDIsOn: Bool
        /// The password period we are in, if any.
        public var current: PasswordPeriod?
        /// The first one still to come.
        public var next: PasswordPeriod?
        public var problem: Problem?
        /// When to call `refresh` again if nothing else happens first.
        public var nextCheck: Date
    }

    public enum Problem: Equatable, Sendable {
        case noCalendarAccess
        case cannotSwitch(reason: String)
    }

    private enum Key {
        static let restHours = "restHours"
        static let keywords = "keywords"
        /// When you last chose the password, or Touch ID, in the panel.
        static let passwordChosenAt = "passwordChosenAt"
        static let touchIDChosenAt = "touchIDChosenAt"
        static let switchedOffByApp = "switchedOffByApp"
    }

    private let touchID: any TouchIDControlling
    private let defaults: UserDefaults
    private let calendar: Calendar
    private let readEvents: @MainActor () -> [CalendarEvent]?

    /// - Parameter events: recent and upcoming events, or nil without access to the calendar.
    public init(
        touchID: any TouchIDControlling, defaults: UserDefaults = .standard,
        calendar: Calendar = .autoupdatingCurrent, events: @escaping @MainActor () -> [CalendarEvent]?
    ) {
        self.touchID = touchID
        self.defaults = defaults
        self.calendar = calendar
        readEvents = events
    }

    /// Kept in the app's preferences. Call `refresh` after a change.
    public var settings: RestSettings {
        get {
            var settings = RestSettings()
            if let hours = defaults.object(forKey: Key.restHours) as? Int {
                let choices = RestSettings.restHourChoices
                settings.restHours = min(max(hours, choices.lowerBound), choices.upperBound)
            }
            if let keywords = defaults.stringArray(forKey: Key.keywords) {
                settings.keywords = keywords
            }
            return settings
        }
        set {
            // Only what changed, so that the rest keeps following the app's defaults.
            let old = settings
            if newValue.restHours != old.restHours { defaults.set(newValue.restHours, forKey: Key.restHours) }
            if newValue.keywords != old.keywords { defaults.set(newValue.keywords, forKey: Key.keywords) }
        }
    }

    public func refresh(now: Date = .now) -> Status {
        let schedule = ClimbingSchedule(settings: settings, calendar: calendar)
        let events = readEvents()

        var periods = (events ?? []).filter(schedule.isClimbing).map(schedule.period(after:))
        if let chosenAt = defaults.object(forKey: Key.passwordChosenAt) as? Date {
            periods.append(schedule.period(from: chosenAt))
        }
        // Choosing Touch ID cancels the periods that had started by then, not the one after your next climb.
        if let chosenAt = defaults.object(forKey: Key.touchIDChosenAt) as? Date {
            periods.removeAll { $0.start <= chosenAt }
        }

        let current = periods.filter { $0.start <= now && now < $0.end }
            .max { ($0.end, $0.start) < ($1.end, $1.start) }
        let next = periods.filter { now < $0.start }.min { $0.start < $1.start }
        // Midnight is always on the list, to pick up events further ahead as the days pass.
        let changes = [current?.end, next?.start, schedule.midnight(1, daysAfter: now)].compactMap { $0 }

        var status = Status(
            touchIDIsOn: true, current: current, next: next,
            problem: events == nil ? .noCalendarAccess : nil, nextCheck: changes.min()!)
        if events == nil {
            // You may be about to allow it in System Settings, which doesn't tell the app.
            status.nextCheck = min(status.nextCheck, now.addingTimeInterval(60))
        }
        do {
            status.touchIDIsOn = try switchTouchID(passwordOnly: current != nil)
        } catch {
            status.touchIDIsOn = (try? touchID.isOn()) ?? true
            status.problem = .cannotSwitch(reason: error.localizedDescription)
            status.nextCheck = min(status.nextCheck, now.addingTimeInterval(5 * 60))
        }
        return status
    }

    /// "Switch to Password Now" in the panel. Lasts as long as after a climb.
    public func choosePassword(now: Date = .now) {
        defaults.set(now, forKey: Key.passwordChosenAt)
    }

    /// "Switch Back to Touch ID" in the panel. Lasts until your next climb.
    public func chooseTouchID(now: Date = .now) {
        defaults.set(now, forKey: Key.touchIDChosenAt)
        // You asked for it, so switch it on even if something else switched it off.
        defaults.set(true, forKey: Key.switchedOffByApp)
    }

    /// Undoes the app's own switch, for when it quits.
    public func restoreTouchID() throws {
        _ = try switchTouchID(passwordOnly: false)
    }

    /// Returns whether Touch ID is on afterwards.
    private func switchTouchID(passwordOnly: Bool) throws -> Bool {
        let isOn = try touchID.isOn()
        if passwordOnly {
            guard isOn else { return false }
            // Noted before switching, so that Touch ID comes back even if the app dies in between.
            defaults.set(true, forKey: Key.switchedOffByApp)
            try touchID.set(on: false)
            return false
        }
        // If you switched Touch ID off yourself, it stays off.
        guard !isOn, defaults.bool(forKey: Key.switchedOffByApp) else {
            defaults.removeObject(forKey: Key.switchedOffByApp)
            return isOn
        }
        try touchID.set(on: true)
        defaults.removeObject(forKey: Key.switchedOffByApp)
        return true
    }
}
