import ArgumentParser
import Foundation
import CalendarKit

struct DeleteCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "delete",
        abstract: "Delete an event"
    )

    @Argument(help: "Name of the calendar (not needed with --event-id)")
    var calendarName: String?

    @Argument(help: "Event title")
    var event: String?

    @Option(name: .long, help: "Event ID (use instead of calendar + title)")
    var eventId: String?

    @Flag(name: .long, help: "Skip confirmation")
    var yes: Bool = false

    @Flag(name: .long, help: "Delete this and all future occurrences (for recurring events)")
    var future: Bool = false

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

            if !yes {
                let spanNote = future ? " and all future occurrences" : ""
                print("Delete '\(found.title)'\(spanNote) from '\(found.calendarTitle)'? [y/N] ", terminator: "")
                guard let response = readLine()?.lowercased(), response == "y" || response == "yes" else {
                    print("Cancelled.")
                    return
                }
            } else {
                FileHandle.standardError.write(
                    Data("Deleting '\(found.title)' from '\(found.calendarTitle)'\n".utf8)
                )
            }

            let span: EventDeleteSpan = future ? .futureEvents : .thisEvent
            try await store.deleteEvent(id: found.id, span: span)

            switch outputFormat {
            case .json: JSONOutput.message("Deleted '\(found.title)'.")
            case .table: TableOutput.printMessage("Deleted '\(found.title)' from '\(found.calendarTitle)'.")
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
