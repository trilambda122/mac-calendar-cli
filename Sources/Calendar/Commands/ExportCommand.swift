import ArgumentParser
import Foundation
import CalendarKit

struct ExportCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "export",
        abstract: "Export events as JSON"
    )

    @Option(name: .long, help: "Export only this calendar")
    var calendar: String?

    @Option(name: .long, help: "Start date (default: today)")
    var from: String?

    @Option(name: .long, help: "End date (default: today + 30 days)")
    var to: String?

    @Option(name: .long, help: "Write to file instead of stdout")
    var file: String?

    mutating func run() async throws {
        let store = EventKitCalendarStore()

        do {
            try await store.requestAccess()

            let range = defaultDateRange()
            let fromDate = from.flatMap { DateTimeParser.parse($0) } ?? range.from
            let toDate = to.flatMap { DateTimeParser.parse($0) } ?? Calendar.current.date(byAdding: .day, value: 30, to: range.from)!

            var events: [CalendarEvent]
            if let calName = calendar {
                events = try await store.fetchEvents(inCalendar: calName, from: fromDate, to: toDate)
            } else {
                events = try await store.fetchAllEvents(from: fromDate, to: toDate)
            }

            let calendars = try await store.fetchCalendars()

            let export = ExportData(
                exportedAt: ISO8601DateFormatter().string(from: Date()),
                calendarCount: calendars.count,
                eventCount: events.count,
                calendars: calendars,
                events: events
            )

            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(export)

            guard let jsonString = String(data: data, encoding: .utf8) else {
                throw CalendarError.saveFailed("Failed to encode JSON")
            }

            if let filePath = file {
                let url = URL(fileURLWithPath: (filePath as NSString).expandingTildeInPath)
                try data.write(to: url, options: .atomic)
                print("Exported \(events.count) events to \(url.path)")
            } else {
                print(jsonString)
            }
        } catch let error as CalendarError {
            printError(error)
            throw ExitCode(error.exitCode)
        }
    }
}

struct ExportData: Codable {
    let exportedAt: String
    let calendarCount: Int
    let eventCount: Int
    let calendars: [CalendarList]
    let events: [CalendarEvent]
}
