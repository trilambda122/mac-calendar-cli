import Foundation

public enum DateTimeFormatters {
    private static let isoDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()

    private static let isoDateTimeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd HH:mm"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()

    private static let displayDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "MMM dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()

    private static let dayHeaderFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "EEE, MMM dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()

    private static let fullDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "MMM dd, yyyy"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()

    // MARK: - Formatting

    public static func formatISO(_ date: Date) -> String {
        isoDateFormatter.string(from: date)
    }

    public static func formatISODateTime(_ date: Date) -> String {
        isoDateTimeFormatter.string(from: date)
    }

    public static func formatTime(_ date: Date) -> String {
        timeFormatter.string(from: date)
    }

    public static func formatDisplayDate(_ date: Date) -> String {
        displayDateFormatter.string(from: date)
    }

    public static func formatDayHeader(_ date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) {
            return "Today, \(displayDateFormatter.string(from: date))"
        }
        if calendar.isDateInTomorrow(date) {
            return "Tomorrow, \(displayDateFormatter.string(from: date))"
        }
        return dayHeaderFormatter.string(from: date)
    }

    public static func formatFullDate(_ date: Date) -> String {
        fullDateFormatter.string(from: date)
    }

    public static func formatTimeRange(_ start: Date, _ end: Date) -> String {
        "\(formatTime(start))-\(formatTime(end))"
    }

    public static func formatDateRange(_ start: Date, _ end: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDate(start, inSameDayAs: end) {
            return formatFullDate(start)
        }
        return "\(formatDisplayDate(start)) - \(formatDisplayDate(end))"
    }

    public static func formatDuration(minutes: Int) -> String {
        if minutes < 60 {
            return "\(minutes)m"
        }
        let hours = minutes / 60
        let mins = minutes % 60
        if mins == 0 {
            return "\(hours)h"
        }
        return "\(hours)h \(mins)m"
    }

    // MARK: - Parsing

    public static func parseDate(_ string: String) -> Date? {
        DateTimeParser.parse(string)
    }
}
