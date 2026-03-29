import ArgumentParser
import Foundation
import CalendarKit

struct DeleteCalendarCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "delete-calendar",
        abstract: "Delete a calendar"
    )

    @Argument(help: "Name of the calendar to delete")
    var name: String

    @Flag(name: .long, help: "Skip confirmation")
    var yes: Bool = false

    @Option(name: .long, help: "Output format (json or table)")
    var format: String?

    mutating func run() async throws {
        let outputFormat = OutputFormat.detect(from: format)
        let store = EventKitCalendarStore()

        do {
            try await store.requestAccess()

            if !yes {
                print("Delete calendar '\(name)' and ALL its events? [y/N] ", terminator: "")
                guard let response = readLine()?.lowercased(), response == "y" || response == "yes" else {
                    print("Cancelled.")
                    return
                }
            } else {
                FileHandle.standardError.write(
                    Data("Deleting calendar '\(name)' and all its events\n".utf8)
                )
            }

            try await store.deleteCalendar(name: name)

            switch outputFormat {
            case .json: JSONOutput.message("Deleted calendar '\(name)'.")
            case .table: TableOutput.printMessage("Deleted calendar '\(name)'.")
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
