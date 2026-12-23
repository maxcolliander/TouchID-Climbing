import ClimbingCore
import EventKit

/// Reads events from every calendar in the Calendar app.
@MainActor
final class CalendarReader {
    /// Made once there is access, because a store from before that can stay empty.
    private var store: EKEventStore?

    /// macOS asks the first time only. After that, the answer is in System Settings.
    func requestAccess() async {
        guard EKEventStore.authorizationStatus(for: .event) == .notDetermined else { return }
        _ = try? await EKEventStore().requestFullAccessToEvents()
    }

    /// Events that can still matter with the longest rest, and those of the next two weeks. Nil without access.
    func events() -> [CalendarEvent]? {
        guard EKEventStore.authorizationStatus(for: .event) == .fullAccess else {
            store = nil
            return nil
        }
        let store = self.store ?? EKEventStore()
        self.store = store

        let day: TimeInterval = 24 * 60 * 60
        let lookBack = Double(RestSettings.restHourChoices.upperBound) * 60 * 60 + day
        let range = store.predicateForEvents(
            withStart: .now.addingTimeInterval(-lookBack), end: .now.addingTimeInterval(14 * day), calendars: nil)
        return store.events(matching: range).filter(isGoingAhead).map { event in
            CalendarEvent(
                title: event.title ?? "", location: event.location ?? "", notes: event.notes ?? "",
                calendarName: event.calendar?.title ?? "", start: event.startDate, end: event.endDate, isAllDay: event.isAllDay)
        }
    }

    private func isGoingAhead(_ event: EKEvent) -> Bool {
        let declined = event.attendees?.contains { $0.isCurrentUser && $0.participantStatus == .declined } ?? false
        return event.status != .canceled && !declined
    }
}
