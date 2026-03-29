import ArgumentParser
import CalendarKit

struct ListCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "list",
        abstract: "Show all iCloud calendars"
    )

    @Option(name: .long, help: "Output format (json or table)")
    var format: String?

    mutating func run() async throws {
        let outputFormat = OutputFormat.detect(from: format)
        let store = EventKitCalendarStore()

        do {
            try await store.requestAccess()
            let range = defaultDateRange()
            let calendars = try await store.fetchCalendarsWithCounts(from: range.from, to: range.to)

            switch outputFormat {
            case .json: JSONOutput.success(calendars)
            case .table: TableOutput.printCalendars(calendars)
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
