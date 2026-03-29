import ArgumentParser
import Foundation
import CalendarKit

struct ShowCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "show",
        abstract: "Show events in a calendar"
    )

    @Argument(help: "Name of the calendar")
    var calendarName: String

    @Option(name: .long, help: "Start date (default: today)")
    var from: String?

    @Option(name: .long, help: "End date (default: today + 7 days)")
    var to: String?

    @Option(name: .long, help: "Output format (json or table)")
    var format: String?

    mutating func run() async throws {
        let outputFormat = OutputFormat.detect(from: format)
        let store = EventKitCalendarStore()

        do {
            try await store.requestAccess()

            let range = defaultDateRange()
            let fromDate = from.flatMap { DateTimeParser.parse($0) } ?? range.from
            let toDate = to.flatMap { DateTimeParser.parse($0) } ?? range.to

            guard fromDate < toDate else {
                throw CalendarError.invalidDateRange
            }

            let events = try await store.fetchEvents(inCalendar: calendarName, from: fromDate, to: toDate)

            switch outputFormat {
            case .json: JSONOutput.success(events)
            case .table: TableOutput.printEvents(events, calendarTitle: calendarName, from: fromDate, to: toDate)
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
