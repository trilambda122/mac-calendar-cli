import ArgumentParser
import CalendarKit

struct CreateCalendarCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "create-calendar",
        abstract: "Create a new calendar"
    )

    @Option(name: .long, help: "Name for the new calendar")
    var name: String

    @Option(name: .long, help: "Output format (json or table)")
    var format: String?

    mutating func run() async throws {
        let outputFormat = OutputFormat.detect(from: format)
        let store = EventKitCalendarStore()

        do {
            try await store.requestAccess()
            let cal = try await store.createCalendar(name: name)

            switch outputFormat {
            case .json: JSONOutput.success(cal)
            case .table:
                TableOutput.printMessage("Created calendar '\(cal.title)'.")
                TableOutput.printCalendar(cal)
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
