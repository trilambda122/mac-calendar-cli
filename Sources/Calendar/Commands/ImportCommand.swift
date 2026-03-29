import ArgumentParser
import Foundation
import CalendarKit

struct ImportCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "import",
        abstract: "Import events from a JSON file"
    )

    @Argument(help: "Path to the JSON file to import")
    var file: String

    @Option(name: .long, help: "Import all events into this calendar")
    var calendar: String?

    @Flag(name: .long, help: "Perform a dry run without creating events")
    var dryRun: Bool = false

    @Option(name: .long, help: "Output format (json or table)")
    var format: String?

    mutating func run() async throws {
        let outputFormat = OutputFormat.detect(from: format)
        let store = EventKitCalendarStore()

        do {
            try await store.requestAccess()

            let url = URL(fileURLWithPath: (file as NSString).expandingTildeInPath)
            guard FileManager.default.fileExists(atPath: url.path) else {
                throw CalendarError.saveFailed("File not found: \(url.path)")
            }

            let attrs = try FileManager.default.attributesOfItem(atPath: url.path)
            let fileSize = attrs[.size] as? UInt64 ?? 0
            let maxSize: UInt64 = 50 * 1024 * 1024
            guard fileSize <= maxSize else {
                throw CalendarError.saveFailed("File too large (\(fileSize / 1024 / 1024) MB). Maximum is 50 MB.")
            }

            let data = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let importData = try decoder.decode(ExportData.self, from: data)

            let existingCalendars = try await store.fetchCalendars()
            var existingNames = Set(existingCalendars.map { $0.title.lowercased() })

            var created = 0
            var skipped = 0
            var calendarsCreated = 0

            for event in importData.events {
                let targetCalendar = calendar ?? event.calendarTitle

                if !existingNames.contains(targetCalendar.lowercased()) {
                    if dryRun {
                        print("[dry-run] Would create calendar: \(targetCalendar)")
                    } else {
                        _ = try await store.createCalendar(name: targetCalendar)
                    }
                    existingNames.insert(targetCalendar.lowercased())
                    calendarsCreated += 1
                }

                if dryRun {
                    print("[dry-run] Would create: \(event.title) in \(targetCalendar)")
                    created += 1
                    continue
                }

                do {
                    _ = try await store.createEvent(
                        title: event.title,
                        inCalendar: targetCalendar,
                        startDate: event.startDate,
                        endDate: event.endDate,
                        isAllDay: event.isAllDay,
                        location: event.location,
                        notes: event.notes,
                        recurrence: event.recurrence
                    )
                    created += 1
                } catch {
                    skipped += 1
                    FileHandle.standardError.write(
                        Data("Warning: Skipped '\(event.title)': \(error.localizedDescription)\n".utf8)
                    )
                }
            }

            let result = ImportResult(
                imported: created,
                skipped: skipped,
                calendarsCreated: calendarsCreated,
                dryRun: dryRun
            )

            switch outputFormat {
            case .json: JSONOutput.success(result)
            case .table:
                let prefix = dryRun ? "[dry-run] " : ""
                print("\(prefix)Imported \(created) events (\(skipped) skipped, \(calendarsCreated) calendars created)")
            }
        } catch let error as CalendarError {
            switch outputFormat {
            case .json: JSONOutput.error(error)
            case .table: printError(error)
            }
            throw ExitCode(error.exitCode)
        } catch {
            let calError = CalendarError.saveFailed("Import failed: \(error.localizedDescription)")
            switch outputFormat {
            case .json: JSONOutput.error(calError)
            case .table: printError(calError)
            }
            throw ExitCode.failure
        }
    }
}

struct ImportResult: Codable {
    let imported: Int
    let skipped: Int
    let calendarsCreated: Int
    let dryRun: Bool
}
