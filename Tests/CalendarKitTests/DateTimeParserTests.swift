import Foundation
import Testing
@testable import CalendarKit

@Test func parsesToday() {
    let result = DateTimeParser.parse("today")
    #expect(result != nil)
    let cal = Calendar.current
    #expect(cal.isDateInToday(result!))
}

@Test func parsesTomorrow() {
    let result = DateTimeParser.parse("tomorrow")
    #expect(result != nil)
    let cal = Calendar.current
    #expect(cal.isDateInTomorrow(result!))
}

@Test func parsesTomorrowAbbrev() {
    let result = DateTimeParser.parse("tmrw")
    #expect(result != nil)
    let cal = Calendar.current
    #expect(cal.isDateInTomorrow(result!))
}

@Test func parsesYesterday() {
    let result = DateTimeParser.parse("yesterday")
    #expect(result != nil)
    let cal = Calendar.current
    #expect(cal.isDateInYesterday(result!))
}

@Test func parsesNextWeek() {
    let result = DateTimeParser.parse("next week")
    #expect(result != nil)
    let expected = Calendar.current.date(byAdding: .day, value: 7, to: Calendar.current.startOfDay(for: Date()))!
    #expect(Calendar.current.isDate(result!, inSameDayAs: expected))
}

@Test func parsesNextMonth() {
    let result = DateTimeParser.parse("next month")
    #expect(result != nil)
    let expected = Calendar.current.date(byAdding: .month, value: 1, to: Calendar.current.startOfDay(for: Date()))!
    #expect(Calendar.current.isDate(result!, inSameDayAs: expected))
}

@Test func parsesInNDays() {
    let result = DateTimeParser.parse("in 3 days")
    #expect(result != nil)
    let expected = Calendar.current.date(byAdding: .day, value: 3, to: Calendar.current.startOfDay(for: Date()))!
    #expect(Calendar.current.isDate(result!, inSameDayAs: expected))
}

@Test func parsesInNWeeks() {
    let result = DateTimeParser.parse("in 2 weeks")
    #expect(result != nil)
    let expected = Calendar.current.date(byAdding: .day, value: 14, to: Calendar.current.startOfDay(for: Date()))!
    #expect(Calendar.current.isDate(result!, inSameDayAs: expected))
}

@Test func parsesWeekdayName() {
    let result = DateTimeParser.parse("friday")
    #expect(result != nil)
    let cal = Calendar.current
    #expect(cal.component(.weekday, from: result!) == 6) // Friday
}

@Test func parsesNextWeekday() {
    let result = DateTimeParser.parse("next monday")
    #expect(result != nil)
    let cal = Calendar.current
    #expect(cal.component(.weekday, from: result!) == 2) // Monday
}

@Test func parsesISODate() {
    let result = DateTimeParser.parse("2026-12-25")
    #expect(result != nil)
    let cal = Calendar.current
    #expect(cal.component(.year, from: result!) == 2026)
    #expect(cal.component(.month, from: result!) == 12)
    #expect(cal.component(.day, from: result!) == 25)
}

@Test func parsesISODateTime() {
    let result = DateTimeParser.parse("2026-04-01 14:30")
    #expect(result != nil)
    let cal = Calendar.current
    #expect(cal.component(.year, from: result!) == 2026)
    #expect(cal.component(.month, from: result!) == 4)
    #expect(cal.component(.day, from: result!) == 1)
    #expect(cal.component(.hour, from: result!) == 14)
    #expect(cal.component(.minute, from: result!) == 30)
}

@Test func parsesTomorrowAtTime() {
    let result = DateTimeParser.parse("tomorrow at 3pm")
    #expect(result != nil)
    let cal = Calendar.current
    #expect(cal.isDateInTomorrow(result!))
    #expect(cal.component(.hour, from: result!) == 15)
    #expect(cal.component(.minute, from: result!) == 0)
}

@Test func parsesWeekdayAtTime() {
    let result = DateTimeParser.parse("next monday at 10:00")
    #expect(result != nil)
    let cal = Calendar.current
    #expect(cal.component(.weekday, from: result!) == 2)
    #expect(cal.component(.hour, from: result!) == 10)
}

@Test func parsesStandaloneTime() {
    let result = DateTimeParser.parse("3pm")
    #expect(result != nil)
    let cal = Calendar.current
    #expect(cal.isDateInToday(result!))
    #expect(cal.component(.hour, from: result!) == 15)
}

@Test func parses24HourTime() {
    let result = DateTimeParser.parse("15:30")
    #expect(result != nil)
    let cal = Calendar.current
    #expect(cal.component(.hour, from: result!) == 15)
    #expect(cal.component(.minute, from: result!) == 30)
}

@Test func parsesTimeWithMinutes() {
    let result = DateTimeParser.parse("tomorrow at 2:45pm")
    #expect(result != nil)
    let cal = Calendar.current
    #expect(cal.component(.hour, from: result!) == 14)
    #expect(cal.component(.minute, from: result!) == 45)
}

@Test func parseDateRange() {
    let result = DateTimeParser.parseDateRange(start: "tomorrow at 3pm", end: "tomorrow at 4pm")
    #expect(result != nil)
    #expect(result!.end.timeIntervalSince(result!.start) == 3600) // 1 hour
}

@Test func parseDateRangeDefaultEnd() {
    let result = DateTimeParser.parseDateRange(start: "tomorrow at 3pm", end: nil)
    #expect(result != nil)
    #expect(result!.end.timeIntervalSince(result!.start) == 3600) // defaults to 1 hour
}

@Test func caseInsensitive() {
    #expect(DateTimeParser.parse("Tomorrow") != nil)
    #expect(DateTimeParser.parse("NEXT WEEK") != nil)
    #expect(DateTimeParser.parse("In 3 Days") != nil)
    #expect(DateTimeParser.parse("Tomorrow At 3PM") != nil)
}

@Test func emptyReturnsNil() {
    #expect(DateTimeParser.parse("") == nil)
    #expect(DateTimeParser.parse("   ") == nil)
}

@Test func invalidReturnsNil() {
    #expect(DateTimeParser.parse("not a date") == nil)
    #expect(DateTimeParser.parse("gobbledygook") == nil)
}
