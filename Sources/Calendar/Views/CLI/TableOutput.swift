import Foundation
import CalendarKit

enum TableOutput {
    private static let nameWidth = 30
    private static let countWidth = 5
    private static let timeWidth = 13
    private static let titleWidth = 30
    private static let locationWidth = 15

    static func printCalendars(_ calendars: [CalendarList]) {
        if calendars.isEmpty {
            print("No calendars found in iCloud.")
            return
        }

        let totalWidth = nameWidth + 2 + countWidth
        let header = pad("Calendar", width: nameWidth) + "  " + lpad("Events", width: countWidth)
        let separator = String(repeating: "─", count: totalWidth)
        print(header)
        print(separator)
        for cal in calendars {
            let line = pad(sanitize(cal.title), width: nameWidth) + "  " + lpad("\(cal.eventCount)", width: countWidth)
            print(line)
        }
        print(separator)
        let total = calendars.reduce(0) { $0 + $1.eventCount }
        print(pad("\(calendars.count) calendars", width: nameWidth) + "  " + lpad("\(total)", width: countWidth))
    }

    static func printEvents(_ events: [CalendarEvent], calendarTitle: String?, from: Date, to: Date) {
        let rangeLabel = DateTimeFormatters.formatDateRange(from, to)
        if let title = calendarTitle {
            print("\(sanitize(title)) (\(rangeLabel))")
        } else {
            print("All Calendars (\(rangeLabel))")
        }

        if events.isEmpty {
            print("No events in this period.")
            return
        }

        let totalWidth = 2 + timeWidth + 1 + titleWidth + 1 + locationWidth
        print(String(repeating: "─", count: totalWidth))

        // Group events by day
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: events) { event in
            calendar.startOfDay(for: event.startDate)
        }
        let sortedDays = grouped.keys.sorted()

        for day in sortedDays {
            let dayHeader = DateTimeFormatters.formatDayHeader(day)
            print(" \(dayHeader)")

            let dayEvents = grouped[day]!.sorted { $0.startDate < $1.startDate }
            for event in dayEvents {
                let timeStr: String
                if event.isAllDay {
                    timeStr = "All day      "
                } else {
                    timeStr = pad(DateTimeFormatters.formatTimeRange(event.startDate, event.endDate), width: timeWidth)
                }

                let title = truncate(sanitize(event.title), width: titleWidth)
                let loc = event.location.map { truncate(sanitize($0), width: locationWidth) } ?? ""
                let recur = event.isRecurring ? " ↻" : ""

                print("   \(timeStr) \(pad(title, width: titleWidth)) \(loc)\(recur)")
            }
        }

        let allDay = events.filter { $0.isAllDay }.count
        let timed = events.count - allDay
        print("\n \(events.count) events (\(timed) timed, \(allDay) all-day)")
    }

    static func printEvent(_ event: CalendarEvent) {
        print("Title:     \(sanitize(event.title))")
        print("Calendar:  \(sanitize(event.calendarTitle))")
        if event.isAllDay {
            print("Date:      \(DateTimeFormatters.formatISO(event.startDate)) (all day)")
        } else {
            print("Start:     \(DateTimeFormatters.formatISODateTime(event.startDate))")
            print("End:       \(DateTimeFormatters.formatISODateTime(event.endDate))")
            print("Duration:  \(DateTimeFormatters.formatDuration(minutes: event.durationMinutes))")
        }
        if let location = event.location, !location.isEmpty {
            print("Location:  \(sanitize(location))")
        }
        if event.availability != .busy {
            print("Status:    \(event.availability.rawValue.capitalized)")
        }
        if let recurrence = event.recurrence {
            print("Repeat:    \(recurrence.displayLabel)")
        }
        if let notes = event.notes, !notes.isEmpty {
            print("Notes:     \(sanitize(notes))")
        }
        if let attendees = event.attendees, !attendees.isEmpty {
            print("Attendees: \(attendees.map { sanitize($0) }.joined(separator: ", "))")
        }
        print("ID:        \(event.id)")
    }

    static func printCalendar(_ cal: CalendarList) {
        print("Name:   \(sanitize(cal.title))")
        print("Events: \(cal.eventCount)")
        print("ID:     \(cal.id)")
    }

    static func printConfig(_ config: UserConfig) {
        print("Configuration")
        print(String(repeating: "─", count: 45))
        print("default-calendar:  \(config.defaultCalendar ?? "(none)")")
        print("default-view:      \(config.defaultView)")
        print("default-range:     \(config.defaultRangeDays) days")
        print("default-sort:      \(config.defaultSort)")
        print("sort-direction:    \(config.sortDirection)")
        print("default-format:    \(config.defaultFormat)")
        print("confirm-delete:    \(config.confirmDelete)")
    }

    static func printMessage(_ msg: String) {
        print(msg)
    }

    // MARK: - Helpers

    private static func pad(_ text: String, width: Int) -> String {
        if text.count >= width { return text }
        return text + String(repeating: " ", count: width - text.count)
    }

    private static func lpad(_ text: String, width: Int) -> String {
        if text.count >= width { return text }
        return String(repeating: " ", count: width - text.count) + text
    }

    private static func truncate(_ text: String, width: Int) -> String {
        guard text.count > width else { return text }
        if width <= 1 { return "\u{2026}" }
        return String(text.prefix(width - 1)) + "\u{2026}"
    }

    private static func sanitize(_ text: String) -> String {
        var result = text
        result = result.replacingOccurrences(
            of: "\u{1b}\\[[0-9;]*[A-Za-z]", with: "", options: .regularExpression
        )
        result = result.replacingOccurrences(
            of: "\u{1b}\\][^\u{07}\u{1b}]*(?:\u{07}|\u{1b}\\\\)", with: "", options: .regularExpression
        )
        result = result.replacingOccurrences(of: "\u{1b}", with: "")
        return result
    }
}
