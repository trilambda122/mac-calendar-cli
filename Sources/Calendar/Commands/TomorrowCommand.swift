import ArgumentParser
import Foundation
import CalendarKit

struct TomorrowCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "tomorrow",
        abstract: "Show tomorrow's events"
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
            let tomorrow = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: Date()))!
            let endOfTomorrow = cal.date(byAdding: .day, value: 1, to: tomorrow)!

            let events: [CalendarEvent]
            if let calName = calendar {
                events = try await store.fetchEvents(inCalendar: calName, from: tomorrow, to: endOfTomorrow)
            } else {
                events = try await store.fetchAllEvents(from: tomorrow, to: endOfTomorrow)
            }

            switch outputFormat {
            case .json: JSONOutput.success(events)
            case .table: TableOutput.printEvents(events, calendarTitle: calendar, from: tomorrow, to: endOfTomorrow)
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
