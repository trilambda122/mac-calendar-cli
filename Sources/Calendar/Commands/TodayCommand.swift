import ArgumentParser
import Foundation
import CalendarKit

struct TodayCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "today",
        abstract: "Show today's events"
    )

    @Option(name: .long, help: "Show only this calendar")
    var calendar: String?

    @Option(name: .long, help: "Output format (json or table)")
    var format: String?

    mutating func run() async throws {
        let outputFormat = OutputFormat.detect(from: format)
        let store = EventKitCalendarStore()

        do {
            try await store.requestAccess()

            let cal = Foundation.Calendar.current
            let from = cal.startOfDay(for: Date())
            let to = cal.date(byAdding: .day, value: 1, to: from)!

            let events: [CalendarEvent]
            if let calName = calendar {
                events = try await store.fetchEvents(inCalendar: calName, from: from, to: to)
            } else {
                events = try await store.fetchAllEvents(from: from, to: to)
            }

            switch outputFormat {
            case .json: JSONOutput.success(events)
            case .table: TableOutput.printEvents(events, calendarTitle: calendar, from: from, to: to)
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
