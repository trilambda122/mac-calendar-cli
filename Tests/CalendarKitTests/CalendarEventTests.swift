import Foundation
import Testing
@testable import CalendarKit

@Test func eventCreation() {
    let event = CalendarEvent(
        id: "test-id",
        title: "Test Event",
        startDate: Date(),
        endDate: Date().addingTimeInterval(3600),
        calendarId: "cal-id",
        calendarTitle: "Work"
    )
    #expect(event.title == "Test Event")
    #expect(event.durationMinutes == 60)
    #expect(!event.isAllDay)
    #expect(!event.isRecurring)
}

@Test func eventCodable() throws {
    let event = CalendarEvent(
        id: "test-id",
        title: "Meeting",
        startDate: Date(timeIntervalSince1970: 1000000),
        endDate: Date(timeIntervalSince1970: 1003600),
        isAllDay: false,
        location: "Room 42",
        calendarId: "cal-1",
        calendarTitle: "Work"
    )

    let encoder = JSONEncoder()
    encoder.dateEncodingStrategy = .iso8601
    let data = try encoder.encode(event)

    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601
    let decoded = try decoder.decode(CalendarEvent.self, from: data)

    #expect(decoded.id == event.id)
    #expect(decoded.title == event.title)
    #expect(decoded.location == event.location)
    #expect(decoded.calendarTitle == event.calendarTitle)
}

@Test func calendarListCreation() {
    let cal = CalendarList(
        id: "cal-1",
        title: "Work",
        color: "#FF0000",
        eventCount: 5
    )
    #expect(cal.title == "Work")
    #expect(cal.eventCount == 5)
}
