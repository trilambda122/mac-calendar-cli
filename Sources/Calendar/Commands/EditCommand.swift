import ArgumentParser
import Foundation
import CalendarKit

struct EditCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "edit",
        abstract: "Edit an existing event"
    )

    @Argument(help: "Name of the calendar (not needed with --event-id)")
    var calendarName: String?

    @Argument(help: "Event title")
    var event: String?

    @Option(name: .long, help: "Event ID (use instead of calendar + title)")
    var eventId: String?

    @Option(name: .long, help: "New title")
    var title: String?

    @Option(name: .long, help: "New start date/time")
    var start: String?

    @Option(name: .long, help: "New end date/time")
    var end: String?

    @Flag(name: .long, help: "Set as all-day event")
    var allDay: Bool = false

    @Option(name: .long, help: "New location")
    var location: String?

    @Flag(name: .long, help: "Remove location")
    var clearLocation: Bool = false

    @Option(name: .long, help: "New notes")
    var notes: String?

    @Option(name: .long, help: "Set repeat (daily, weekly, monthly, yearly)")
    var `repeat`: String?

    @Flag(name: .long, help: "Remove recurrence")
    var clearRepeat: Bool = false

    @Option(name: .long, help: "Output format (json or table)")
    var format: String?

    mutating func run() async throws {
        let outputFormat = OutputFormat.detect(from: format)
        let store = EventKitCalendarStore()

        do {
            try await store.requestAccess()

            let found: CalendarEvent
            if let eid = eventId {
                found = try await store.findEventById(id: eid)
            } else {
                guard let cal = calendarName, let ev = event else {
                    throw CalendarError.eventNotFound("Provide calendar + title, or --event-id")
                }
                let range = defaultDateRange()
                found = try await store.findEventByTitle(title: ev, inCalendar: cal, from: range.from, to: range.to)
            }

            let startDate = start.flatMap { DateTimeParser.parse($0) }
            let endDate = end.flatMap { DateTimeParser.parse($0) }

            var recurrence: RecurrenceInfo?
            if let rep = self.repeat {
                if let freq = RecurrenceFrequency(rawValue: rep.lowercased()) {
                    recurrence = RecurrenceInfo(frequency: freq)
                }
            }

            let updated = try await store.updateEvent(
                id: found.id,
                title: title,
                startDate: startDate,
                endDate: endDate,
                isAllDay: allDay ? true : nil,
                location: location,
                clearLocation: clearLocation,
                notes: notes,
                recurrence: recurrence,
                clearRecurrence: clearRepeat
            )

            switch outputFormat {
            case .json: JSONOutput.success(updated)
            case .table:
                TableOutput.printMessage("Updated '\(updated.title)'.")
                TableOutput.printEvent(updated)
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
