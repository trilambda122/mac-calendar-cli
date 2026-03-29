@preconcurrency import EventKit
import Foundation
import CalendarKit

// SAFETY: EventKitCalendarStore is only accessed from a single task at a time.
// The CLI creates one per command invocation, and the TUI processes
// input sequentially. Do not use concurrently without adding serialization.
final class EventKitCalendarStore: CalendarStoreProtocol, @unchecked Sendable {
    nonisolated(unsafe) private let store = EKEventStore()

    // MARK: - Access

    func requestAccess() async throws {
        let granted = try await store.requestFullAccessToEvents()
        guard granted else {
            throw CalendarError.permissionDenied
        }
    }

    // MARK: - iCloud Calendars

    private func iCloudCalendars() throws -> [EKCalendar] {
        let iCloudSources = store.sources.filter {
            $0.sourceType == .calDAV && $0.title == "iCloud"
        }
        guard !iCloudSources.isEmpty else {
            throw CalendarError.noICloudAccount
        }

        var calendars: [EKCalendar] = []
        for source in iCloudSources {
            calendars.append(contentsOf: source.calendars(for: .event))
        }
        return calendars.sorted {
            $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending
        }
    }

    // MARK: - Calendar Operations

    func fetchCalendars() async throws -> [CalendarList] {
        let calendars = try iCloudCalendars()
        return calendars.map { cal in
            CalendarList(
                id: cal.calendarIdentifier,
                title: cal.title,
                color: hexColor(from: cal.cgColor),
                eventCount: 0
            )
        }
    }

    func fetchCalendarsWithCounts(from: Date, to: Date) async throws -> [CalendarList] {
        let calendars = try iCloudCalendars()
        return calendars.map { cal in
            let predicate = store.predicateForEvents(withStart: from, end: to, calendars: [cal])
            let events = store.events(matching: predicate)
            return CalendarList(
                id: cal.calendarIdentifier,
                title: cal.title,
                color: hexColor(from: cal.cgColor),
                eventCount: events.count
            )
        }
    }

    func createCalendar(name: String) async throws -> CalendarList {
        guard let source = store.sources.first(where: {
            $0.sourceType == .calDAV && $0.title == "iCloud" && !$0.calendars(for: .event).isEmpty
        }) ?? store.sources.first(where: {
            $0.sourceType == .calDAV && $0.title == "iCloud"
        }) else {
            throw CalendarError.noICloudAccount
        }
        let calendar = EKCalendar(for: .event, eventStore: store)
        calendar.title = name
        calendar.source = source
        try store.saveCalendar(calendar, commit: true)

        return CalendarList(
            id: calendar.calendarIdentifier,
            title: calendar.title,
            color: hexColor(from: calendar.cgColor),
            eventCount: 0
        )
    }

    func renameCalendar(oldName: String, newName: String) async throws -> CalendarList {
        let calendar = try findCalendar(named: oldName)
        calendar.title = newName
        try store.saveCalendar(calendar, commit: true)

        return CalendarList(
            id: calendar.calendarIdentifier,
            title: calendar.title,
            color: hexColor(from: calendar.cgColor),
            eventCount: 0
        )
    }

    func deleteCalendar(name: String) async throws {
        let calendar = try findCalendar(named: name)
        try store.removeCalendar(calendar, commit: true)
    }

    // MARK: - Event Operations

    func fetchEvents(inCalendar name: String, from: Date, to: Date) async throws -> [CalendarEvent] {
        let calendar = try findCalendar(named: name)
        let predicate = store.predicateForEvents(withStart: from, end: to, calendars: [calendar])
        let events = store.events(matching: predicate)
        return events.map { toCalendarEvent($0) }
    }

    func fetchAllEvents(from: Date, to: Date) async throws -> [CalendarEvent] {
        let calendars = try iCloudCalendars()
        let predicate = store.predicateForEvents(withStart: from, end: to, calendars: calendars)
        let events = store.events(matching: predicate)
        return events.map { toCalendarEvent($0) }
    }

    func createEvent(
        title: String,
        inCalendar calendarName: String,
        startDate: Date,
        endDate: Date,
        isAllDay: Bool,
        location: String?,
        notes: String?,
        recurrence: RecurrenceInfo?
    ) async throws -> CalendarEvent {
        let calendar = try findCalendar(named: calendarName)
        let event = EKEvent(eventStore: store)
        event.title = title
        event.calendar = calendar
        event.startDate = startDate
        event.endDate = endDate
        event.isAllDay = isAllDay
        event.location = location
        event.notes = notes
        if let recurrence = recurrence {
            event.addRecurrenceRule(toEKRecurrenceRule(recurrence))
        }
        try store.save(event, span: .thisEvent, commit: true)
        return toCalendarEvent(event)
    }

    func updateEvent(
        id: String,
        title: String?,
        startDate: Date?,
        endDate: Date?,
        isAllDay: Bool?,
        location: String?,
        clearLocation: Bool,
        notes: String?,
        recurrence: RecurrenceInfo?,
        clearRecurrence: Bool
    ) async throws -> CalendarEvent {
        let event = try findEvent(id: id)
        if let title = title { event.title = title }
        if let startDate = startDate { event.startDate = startDate }
        if let endDate = endDate { event.endDate = endDate }
        if let isAllDay = isAllDay { event.isAllDay = isAllDay }
        if clearLocation {
            event.location = nil
        } else if let location = location {
            event.location = location
        }
        if let notes = notes { event.notes = notes }
        if clearRecurrence {
            if let rules = event.recurrenceRules {
                for rule in rules { event.removeRecurrenceRule(rule) }
            }
        } else if let recurrence = recurrence {
            if let rules = event.recurrenceRules {
                for rule in rules { event.removeRecurrenceRule(rule) }
            }
            event.addRecurrenceRule(toEKRecurrenceRule(recurrence))
        }
        try store.save(event, span: .thisEvent, commit: true)
        return toCalendarEvent(event)
    }

    func deleteEvent(id: String, span: EventDeleteSpan) async throws {
        let event = try findEvent(id: id)
        let ekSpan: EKSpan = span == .futureEvents ? .futureEvents : .thisEvent
        try store.remove(event, span: ekSpan, commit: true)
    }

    // MARK: - Lookup Helpers

    func findEventByTitle(title: String, inCalendar calendarName: String, from: Date, to: Date) async throws -> CalendarEvent {
        let events = try await fetchEvents(inCalendar: calendarName, from: from, to: to)

        // Try ID match
        if let match = events.first(where: { $0.id == title }) {
            return match
        }

        // Exact title match
        if let match = events.first(where: { $0.title == title }) {
            return match
        }

        // Case-insensitive
        if let match = events.first(where: {
            $0.title.localizedCaseInsensitiveCompare(title) == .orderedSame
        }) {
            return match
        }

        // Prefix
        let prefixMatches = events.filter {
            $0.title.lowercased().hasPrefix(title.lowercased())
        }
        if prefixMatches.count == 1 { return prefixMatches[0] }

        // Substring
        let substringMatches = events.filter {
            $0.title.lowercased().contains(title.lowercased())
        }
        if substringMatches.count == 1 { return substringMatches[0] }
        if substringMatches.count > 1 {
            throw CalendarError.ambiguousMatch(title, substringMatches.map { $0.title })
        }

        throw CalendarError.eventNotFound(title)
    }

    func findEventById(id: String) async throws -> CalendarEvent {
        let event = try findEvent(id: id)
        return toCalendarEvent(event)
    }

    // MARK: - Private Helpers

    private func findCalendar(named name: String) throws -> EKCalendar {
        let calendars = try iCloudCalendars()

        // Try ID match first
        if let calendar = calendars.first(where: { $0.calendarIdentifier == name }) {
            return calendar
        }

        // Then name match
        guard let calendar = calendars.first(where: {
            $0.title.localizedCaseInsensitiveCompare(name) == .orderedSame
        }) else {
            throw CalendarError.calendarNotFound(name)
        }
        return calendar
    }

    private func findEvent(id: String) throws -> EKEvent {
        guard let item = store.calendarItem(withIdentifier: id) as? EKEvent else {
            throw CalendarError.eventNotFound(id)
        }
        return item
    }

    private func toCalendarEvent(_ ekEvent: EKEvent) -> CalendarEvent {
        CalendarEvent(
            id: ekEvent.calendarItemIdentifier,
            title: ekEvent.title ?? "Untitled",
            startDate: ekEvent.startDate,
            endDate: ekEvent.endDate,
            isAllDay: ekEvent.isAllDay,
            location: ekEvent.location,
            notes: ekEvent.notes,
            url: ekEvent.url?.absoluteString,
            availability: toAvailability(ekEvent.availability),
            calendarId: ekEvent.calendar.calendarIdentifier,
            calendarTitle: ekEvent.calendar.title,
            recurrence: toRecurrenceInfo(ekEvent.recurrenceRules),
            attendees: ekEvent.attendees?.map { $0.name ?? $0.url.absoluteString }
        )
    }

    private func toAvailability(_ availability: EKEventAvailability) -> EventAvailability {
        switch availability {
        case .busy: return .busy
        case .free: return .free
        case .tentative: return .tentative
        case .unavailable: return .unavailable
        case .notSupported: return .busy
        @unknown default: return .busy
        }
    }

    private func toRecurrenceInfo(_ rules: [EKRecurrenceRule]?) -> RecurrenceInfo? {
        guard let rule = rules?.first else { return nil }
        let freq: RecurrenceFrequency
        switch rule.frequency {
        case .daily: freq = .daily
        case .weekly: freq = .weekly
        case .monthly: freq = .monthly
        case .yearly: freq = .yearly
        @unknown default: freq = .daily
        }
        return RecurrenceInfo(frequency: freq, interval: rule.interval)
    }

    private func toEKRecurrenceRule(_ info: RecurrenceInfo) -> EKRecurrenceRule {
        let freq: EKRecurrenceFrequency
        switch info.frequency {
        case .daily: freq = .daily
        case .weekly: freq = .weekly
        case .monthly: freq = .monthly
        case .yearly: freq = .yearly
        }
        return EKRecurrenceRule(
            recurrenceWith: freq,
            interval: info.interval,
            end: nil
        )
    }

    private func hexColor(from cgColor: CGColor) -> String {
        guard let components = cgColor.components, components.count >= 3 else {
            return "#007AFF"
        }
        let r = Int(components[0] * 255)
        let g = Int(components[1] * 255)
        let b = Int(components[2] * 255)
        return String(format: "#%02X%02X%02X", r, g, b)
    }
}
