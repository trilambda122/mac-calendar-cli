import Foundation
import Testing
@testable import CalendarKit

@Test func formatISO() {
    let date = Date(timeIntervalSince1970: 1000000)
    let result = DateTimeFormatters.formatISO(date)
    #expect(result.contains("-"))
    #expect(result.count == 10)
}

@Test func formatISODateTime() {
    let date = Date(timeIntervalSince1970: 1000000)
    let result = DateTimeFormatters.formatISODateTime(date)
    #expect(result.contains(" "))
    #expect(result.count == 16) // YYYY-MM-DD HH:MM
}

@Test func formatTime() {
    let cal = Calendar.current
    let date = cal.date(bySettingHour: 14, minute: 30, second: 0, of: Date())!
    let result = DateTimeFormatters.formatTime(date)
    #expect(result == "14:30")
}

@Test func formatTimeRange() {
    let cal = Calendar.current
    let start = cal.date(bySettingHour: 9, minute: 0, second: 0, of: Date())!
    let end = cal.date(bySettingHour: 10, minute: 30, second: 0, of: Date())!
    let result = DateTimeFormatters.formatTimeRange(start, end)
    #expect(result == "09:00-10:30")
}

@Test func formatDurationMinutes() {
    #expect(DateTimeFormatters.formatDuration(minutes: 30) == "30m")
}

@Test func formatDurationHours() {
    #expect(DateTimeFormatters.formatDuration(minutes: 120) == "2h")
}

@Test func formatDurationMixed() {
    #expect(DateTimeFormatters.formatDuration(minutes: 90) == "1h 30m")
}

@Test func formatDayHeaderToday() {
    let result = DateTimeFormatters.formatDayHeader(Date())
    #expect(result.contains("Today"))
}

@Test func recurrenceDisplayLabel() {
    let daily = RecurrenceInfo(frequency: .daily)
    #expect(daily.displayLabel == "Daily")

    let every2Weeks = RecurrenceInfo(frequency: .weekly, interval: 2)
    #expect(every2Weeks.displayLabel == "Every 2 weeks")
}

@Test func eventAvailabilityCases() {
    #expect(EventAvailability.allCases.count == 4)
    #expect(EventAvailability.busy.rawValue == "busy")
    #expect(EventAvailability.free.rawValue == "free")
}
