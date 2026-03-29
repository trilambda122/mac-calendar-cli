import Foundation

public enum CalendarError: LocalizedError, Sendable {
    case permissionDenied
    case noCalendarSource
    case calendarNotFound(String)
    case eventNotFound(String)
    case ambiguousMatch(String, [String])
    case saveFailed(String)
    case fetchFailed
    case invalidDate(String)
    case invalidDateRange

    public var errorDescription: String? {
        switch self {
        case .permissionDenied:
            return "Calendar access denied. Enable in System Settings > Privacy & Security > Calendars."
        case .noCalendarSource:
            return "No calendar source found. Please sign in to iCloud or add a calendar account in System Settings."
        case .calendarNotFound(let name):
            return "No calendar named '\(name)' found in iCloud."
        case .eventNotFound(let name):
            return "No event matching '\(name)' found."
        case .ambiguousMatch(let query, let matches):
            return "Multiple events match '\(query)': \(matches.joined(separator: ", "))"
        case .saveFailed(let reason):
            return "Failed to save: \(reason)"
        case .fetchFailed:
            return "Failed to fetch events."
        case .invalidDate(let input):
            return "Invalid date: '\(input)'. Use YYYY-MM-DD or natural language."
        case .invalidDateRange:
            return "Invalid date range: start date must be before end date."
        }
    }

    public var errorCode: String {
        switch self {
        case .permissionDenied: return "permission_denied"
        case .noCalendarSource: return "no_calendar_source"
        case .calendarNotFound: return "calendar_not_found"
        case .eventNotFound: return "event_not_found"
        case .ambiguousMatch: return "ambiguous_match"
        case .saveFailed: return "save_failed"
        case .fetchFailed: return "fetch_failed"
        case .invalidDate: return "invalid_date"
        case .invalidDateRange: return "invalid_date_range"
        }
    }

    public var exitCode: Int32 {
        switch self {
        case .permissionDenied: return 3
        case .calendarNotFound, .eventNotFound: return 2
        default: return 1
        }
    }
}

public enum EventDeleteSpan: Sendable {
    case thisEvent
    case futureEvents
}

public protocol CalendarStoreProtocol: Sendable {
    func requestAccess() async throws
    func fetchCalendars() async throws -> [CalendarList]
    func fetchEvents(inCalendar name: String, from: Date, to: Date) async throws -> [CalendarEvent]
    func fetchAllEvents(from: Date, to: Date) async throws -> [CalendarEvent]
    func createEvent(
        title: String,
        inCalendar: String,
        startDate: Date,
        endDate: Date,
        isAllDay: Bool,
        location: String?,
        notes: String?,
        recurrence: RecurrenceInfo?
    ) async throws -> CalendarEvent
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
    ) async throws -> CalendarEvent
    func deleteEvent(id: String, span: EventDeleteSpan) async throws
    func createCalendar(name: String) async throws -> CalendarList
    func renameCalendar(oldName: String, newName: String) async throws -> CalendarList
    func deleteCalendar(name: String) async throws
    func findEventByTitle(title: String, inCalendar: String, from: Date, to: Date) async throws -> CalendarEvent
    func findEventById(id: String) async throws -> CalendarEvent
}
