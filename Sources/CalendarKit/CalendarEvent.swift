import Foundation

public enum EventAvailability: String, Codable, Sendable, CaseIterable {
    case busy
    case free
    case tentative
    case unavailable
}

public struct CalendarEvent: Identifiable, Codable, Sendable {
    public let id: String
    public var title: String
    public var startDate: Date
    public var endDate: Date
    public var isAllDay: Bool
    public var location: String?
    public var notes: String?
    public var url: String?
    public var availability: EventAvailability
    public var calendarId: String
    public var calendarTitle: String
    public var recurrence: RecurrenceInfo?
    public var attendees: [String]?

    public init(
        id: String,
        title: String,
        startDate: Date,
        endDate: Date,
        isAllDay: Bool = false,
        location: String? = nil,
        notes: String? = nil,
        url: String? = nil,
        availability: EventAvailability = .busy,
        calendarId: String,
        calendarTitle: String,
        recurrence: RecurrenceInfo? = nil,
        attendees: [String]? = nil
    ) {
        self.id = id
        self.title = title
        self.startDate = startDate
        self.endDate = endDate
        self.isAllDay = isAllDay
        self.location = location
        self.notes = notes
        self.url = url
        self.availability = availability
        self.calendarId = calendarId
        self.calendarTitle = calendarTitle
        self.recurrence = recurrence
        self.attendees = attendees
    }

    public var isRecurring: Bool {
        recurrence != nil
    }

    public var durationMinutes: Int {
        Int(endDate.timeIntervalSince(startDate) / 60)
    }
}
