import Foundation
import CalendarKit

enum FormField: Int, CaseIterable {
    case title = 0
    case startDate
    case endDate
    case allDay
    case location
    case recurrence
    case notes
}

enum SortField: Int, CaseIterable {
    case startDate = 0
    case title
    case calendar

    var label: String {
        switch self {
        case .startDate: return "Start Date"
        case .title: return "Title"
        case .calendar: return "Calendar"
        }
    }
}

enum SortDirection {
    case ascending
    case descending

    var label: String {
        switch self {
        case .ascending: return "▲"
        case .descending: return "▼"
        }
    }

    mutating func toggle() {
        self = self == .ascending ? .descending : .ascending
    }
}

final class AppState {
    var calendars: [CalendarList] = []
    var currentCalendarIndex: Int = 0
    var events: [CalendarEvent] = []
    var currentEventIndex: Int = 0
    var activePanel: Panel = .calendars
    var screen: Screen = .main
    var statusMessage: String?
    var statusIsError: Bool = false
    var terminalWidth: Int = 80
    var terminalHeight: Int = 24
    var calendarScrollOffset: Int = 0
    var eventScrollOffset: Int = 0

    // Date range
    var dateRangeStart: Date = Calendar.current.startOfDay(for: Date())
    var dateRangeEnd: Date = Calendar.current.date(byAdding: .day, value: 7, to: Calendar.current.startOfDay(for: Date()))!
    var viewMode: ViewMode = .week

    // Search/filter
    var isFiltering: Bool = false
    var filterText: String = ""

    // Sort
    var sortField: SortField = .startDate
    var sortDirection: SortDirection = .ascending
    var sortMenuIndex: Int = 0

    // Form state
    var formFields: [FormField: TextInput] = [:]
    var activeFormField: FormField = .title
    var editingEventId: String?
    var deleteTarget: String?
    var deleteTargetId: String?
    var deleteTargetIsRecurring: Bool = false

    var selectedCalendar: CalendarList? {
        guard currentCalendarIndex >= 0 && currentCalendarIndex < calendars.count else { return nil }
        return calendars[currentCalendarIndex]
    }

    var selectedEvent: CalendarEvent? {
        let items = filteredEvents
        guard currentEventIndex >= 0 && currentEventIndex < items.count else { return nil }
        return items[currentEventIndex]
    }

    var filteredEvents: [CalendarEvent] {
        var items = events
        if isFiltering && !filterText.isEmpty {
            let query = filterText.lowercased()
            items = items.filter {
                $0.title.lowercased().contains(query) ||
                ($0.location?.lowercased().contains(query) ?? false)
            }
        }
        items.sort { a, b in
            let result: Bool
            switch sortField {
            case .startDate:
                result = a.startDate < b.startDate
            case .title:
                result = a.title.localizedCaseInsensitiveCompare(b.title) == .orderedAscending
            case .calendar:
                result = a.calendarTitle.localizedCaseInsensitiveCompare(b.calendarTitle) == .orderedAscending
            }
            return sortDirection == .ascending ? result : !result
        }
        return items
    }

    // MARK: - Date Range

    func shiftDateRange(by days: Int) {
        let cal = Calendar.current
        dateRangeStart = cal.date(byAdding: .day, value: days, to: dateRangeStart)!
        dateRangeEnd = cal.date(byAdding: .day, value: days, to: dateRangeEnd)!
    }

    func resetDateRange() {
        let cal = Calendar.current
        dateRangeStart = cal.startOfDay(for: Date())
        dateRangeEnd = cal.date(byAdding: .day, value: viewMode.rangeDays, to: dateRangeStart)!
    }

    // MARK: - Form Helpers

    func initCreateForm() {
        let cal = Calendar.current
        let defaultStart = cal.date(bySettingHour: 9, minute: 0, second: 0, of: Date()) ?? Date()
        let defaultEnd = defaultStart.addingTimeInterval(3600)

        formFields = [
            .title: TextInput(label: "Title", placeholder: "Event title"),
            .startDate: TextInput(label: "Start", text: DateTimeFormatters.formatISODateTime(defaultStart), placeholder: "YYYY-MM-DD HH:MM or natural"),
            .endDate: TextInput(label: "End", text: DateTimeFormatters.formatISODateTime(defaultEnd), placeholder: "YYYY-MM-DD HH:MM or natural"),
            .allDay: TextInput(label: "All Day", placeholder: "yes/no"),
            .location: TextInput(label: "Location", placeholder: "(optional)"),
            .recurrence: TextInput(label: "Repeat", placeholder: "daily/weekly/monthly/yearly"),
            .notes: TextInput(label: "Notes", placeholder: "(optional)"),
        ]
        activeFormField = .title
        editingEventId = nil
    }

    func initEditForm(from event: CalendarEvent) {
        let recurrenceLabel = event.recurrence?.frequency.rawValue ?? ""

        formFields = [
            .title: TextInput(label: "Title", text: event.title, placeholder: "Event title"),
            .startDate: TextInput(label: "Start", text: DateTimeFormatters.formatISODateTime(event.startDate), placeholder: "YYYY-MM-DD HH:MM"),
            .endDate: TextInput(label: "End", text: DateTimeFormatters.formatISODateTime(event.endDate), placeholder: "YYYY-MM-DD HH:MM"),
            .allDay: TextInput(label: "All Day", text: event.isAllDay ? "yes" : "no", placeholder: "yes/no"),
            .location: TextInput(label: "Location", text: event.location ?? "", placeholder: "(optional)"),
            .recurrence: TextInput(label: "Repeat", text: recurrenceLabel, placeholder: "daily/weekly/monthly/yearly"),
            .notes: TextInput(label: "Notes", text: event.notes ?? "", placeholder: "(optional)"),
        ]
        activeFormField = .title
        editingEventId = event.id
    }

    func initCreateCalendarForm() {
        formFields = [
            .title: TextInput(label: "Name", placeholder: "Calendar name"),
        ]
        activeFormField = .title
        editingEventId = nil
    }

    func initRenameCalendarForm(from cal: CalendarList) {
        formFields = [
            .title: TextInput(label: "Name", text: cal.title, placeholder: "Calendar name"),
        ]
        activeFormField = .title
        editingEventId = cal.id
    }

    func initDeleteConfirm(event: CalendarEvent) {
        deleteTarget = event.title
        deleteTargetId = event.id
        deleteTargetIsRecurring = event.isRecurring
    }

    func initDeleteCalendarConfirm(cal: CalendarList) {
        deleteTarget = cal.title
        deleteTargetId = cal.id
        deleteTargetIsRecurring = false
    }

    func clearForm() {
        formFields = [:]
        editingEventId = nil
        deleteTarget = nil
        deleteTargetId = nil
        deleteTargetIsRecurring = false
    }
}
