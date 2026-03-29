import ArgumentParser
import Foundation
import CalendarKit

struct AddCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "add",
        abstract: "Create a new event"
    )

    @Argument(help: "Name of the calendar")
    var calendarName: String

    @Option(name: .long, help: "Event title")
    var title: String

    @Option(name: .long, help: "Start date/time (e.g. 'tomorrow at 3pm', '2026-04-01 14:30')")
    var start: String

    @Option(name: .long, help: "End date/time (default: start + 1 hour)")
    var end: String?

    @Flag(name: .long, help: "All-day event")
    var allDay: Bool = false

    @Option(name: .long, help: "Location")
    var location: String?

    @Option(name: .long, help: "Notes")
    var notes: String?

    @Option(name: .long, help: "Repeat (daily, weekly, monthly, yearly)")
    var `repeat`: String?

    @Option(name: .long, help: "Repeat interval (default: 1)")
    var every: Int?

    @Option(name: .long, help: "Output format (json or table)")
    var format: String?

    mutating func run() async throws {
        let outputFormat = OutputFormat.detect(from: format)
        let store = EventKitCalendarStore()

        do {
            try await store.requestAccess()

            guard let startDate = DateTimeParser.parse(start) else {
                throw CalendarError.invalidDate(start)
            }

            let endDate: Date
            if allDay {
                endDate = Foundation.Calendar.current.date(byAdding: .day, value: 1, to: Foundation.Calendar.current.startOfDay(for: startDate))!
            } else if let end = end {
                guard let parsed = DateTimeParser.parse(end) else {
                    throw CalendarError.invalidDate(end)
                }
                endDate = parsed
            } else {
                endDate = startDate.addingTimeInterval(3600) // default 1 hour
            }

            var recurrence: RecurrenceInfo?
            if let rep = self.repeat {
                guard let freq = RecurrenceFrequency(rawValue: rep.lowercased()) else {
                    FileHandle.standardError.write(Data("Warning: Unknown repeat '\(rep)', ignoring.\n".utf8))
                    recurrence = nil
                    return
                }
                recurrence = RecurrenceInfo(frequency: freq, interval: every ?? 1)
            }

            let event = try await store.createEvent(
                title: title,
                inCalendar: calendarName,
                startDate: startDate,
                endDate: endDate,
                isAllDay: allDay,
                location: location,
                notes: notes,
                recurrence: recurrence
            )

            switch outputFormat {
            case .json: JSONOutput.success(event)
            case .table:
                TableOutput.printMessage("Created event '\(event.title)' in '\(calendarName)'.")
                TableOutput.printEvent(event)
            }
        } catch let error as CalendarError {
            switch outputFormat {
            case .json: JSONOutput.error(error)
            case .table: printError(error)
            }
            throw ExitCode(error.exitCode)
        }
    }
}
