import Foundation
import CalendarKit

func printError(_ error: CalendarError) {
    FileHandle.standardError.write(Data("Error: \(error.errorDescription ?? "Unknown error")\n".utf8))
}

/// Default date range: today to today + 7 days
func defaultDateRange() -> (from: Date, to: Date) {
    let now = Date()
    let from = Calendar.current.startOfDay(for: now)
    let to = Calendar.current.date(byAdding: .day, value: 7, to: from)!
    return (from, to)
}
