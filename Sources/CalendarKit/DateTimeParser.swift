import Foundation

public enum DateTimeParser {
    /// Parse a natural language date/time string into a Date.
    /// Supports: "today", "tomorrow", "next friday", "in 3 days",
    /// "tomorrow at 3pm", "2026-04-01 14:30", "3pm", etc.
    /// Returns nil if unparseable.
    public static func parse(_ input: String) -> Date? {
        let trimmed = input.trimmingCharacters(in: .whitespaces).lowercased()
        guard !trimmed.isEmpty else { return nil }

        // Try full datetime formats first (ISO with time)
        if let date = parseISODateTime(trimmed) { return date }

        // Split into date part and time part at "at" or space before time pattern
        let (datePart, timePart) = splitDateAndTime(trimmed)

        // Parse the date portion
        let baseDate: Date?
        if let dp = datePart {
            baseDate = parseNaturalDate(dp)
        } else {
            // Time-only input like "3pm" — use today
            baseDate = Date()
        }

        guard let date = baseDate else {
            // Last resort: try ISO date only
            return parseISODate(trimmed)
        }

        // Apply time if present
        if let tp = timePart, let time = parseTime(tp) {
            return applyTime(time, to: date)
        }

        return date
    }

    /// Parse a start/end pair. If end is nil, defaults to start + 1 hour.
    public static func parseDateRange(start: String, end: String?) -> (start: Date, end: Date)? {
        guard let startDate = parse(start) else { return nil }

        if let end = end, let endDate = parse(end) {
            return (startDate, endDate)
        }

        // Default: 1 hour duration
        let endDate = startDate.addingTimeInterval(3600)
        return (startDate, endDate)
    }

    // MARK: - ISO Formats

    private static let isoDateTimeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd HH:mm"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()

    private static let isoDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()

    private static func parseISODateTime(_ input: String) -> Date? {
        // Try "2026-04-01 14:30" and "2026-04-01T14:30"
        let normalized = input.replacingOccurrences(of: "t", with: " ")
        return isoDateTimeFormatter.date(from: normalized)
    }

    private static func parseISODate(_ input: String) -> Date? {
        guard let date = isoDateFormatter.date(from: input) else { return nil }
        // Set to 9am by default for date-only input
        return applyTime((9, 0), to: date)
    }

    // MARK: - Split Date and Time

    private static func splitDateAndTime(_ input: String) -> (date: String?, time: String?) {
        // Check for "at" separator: "tomorrow at 3pm"
        if let atRange = input.range(of: " at ") {
            let datePart = String(input[input.startIndex..<atRange.lowerBound])
            let timePart = String(input[atRange.upperBound...])
            return (datePart, timePart)
        }

        // Check if the whole input is a time: "3pm", "15:30"
        if parseTime(input) != nil {
            return (nil, input)
        }

        // No time component
        return (input, nil)
    }

    // MARK: - Time Parsing

    private static func parseTime(_ input: String) -> (hour: Int, minute: Int)? {
        let trimmed = input.trimmingCharacters(in: .whitespaces)

        // "3pm", "3:30pm", "12am", "12:00am"
        let pattern12 = #"^(\d{1,2})(?::(\d{2}))?\s*(am|pm)$"#
        if let regex = try? NSRegularExpression(pattern: pattern12),
           let match = regex.firstMatch(in: trimmed, range: NSRange(trimmed.startIndex..., in: trimmed)),
           let hourRange = Range(match.range(at: 1), in: trimmed),
           var hour = Int(trimmed[hourRange]) {
            let minute: Int
            if match.range(at: 2).location != NSNotFound,
               let minRange = Range(match.range(at: 2), in: trimmed) {
                minute = Int(trimmed[minRange]) ?? 0
            } else {
                minute = 0
            }
            if let ampmRange = Range(match.range(at: 3), in: trimmed) {
                let ampm = String(trimmed[ampmRange])
                if ampm == "pm" && hour != 12 { hour += 12 }
                if ampm == "am" && hour == 12 { hour = 0 }
            }
            guard hour >= 0 && hour <= 23 && minute >= 0 && minute <= 59 else { return nil }
            return (hour, minute)
        }

        // "15:30", "9:00"
        let pattern24 = #"^(\d{1,2}):(\d{2})$"#
        if let regex = try? NSRegularExpression(pattern: pattern24),
           let match = regex.firstMatch(in: trimmed, range: NSRange(trimmed.startIndex..., in: trimmed)),
           let hourRange = Range(match.range(at: 1), in: trimmed),
           let minRange = Range(match.range(at: 2), in: trimmed),
           let hour = Int(trimmed[hourRange]),
           let minute = Int(trimmed[minRange]) {
            guard hour >= 0 && hour <= 23 && minute >= 0 && minute <= 59 else { return nil }
            return (hour, minute)
        }

        return nil
    }

    // MARK: - Natural Language Date

    private static func parseNaturalDate(_ input: String) -> Date? {
        let calendar = Calendar.current
        let now = Date()

        switch input {
        case "today":
            return calendar.startOfDay(for: now)
        case "tomorrow", "tmrw":
            return calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now))
        case "yesterday":
            return calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: now))
        default:
            break
        }

        if input == "next week" {
            return calendar.date(byAdding: .day, value: 7, to: calendar.startOfDay(for: now))
        }
        if input == "next month" {
            return calendar.date(byAdding: .month, value: 1, to: calendar.startOfDay(for: now))
        }
        if input == "next year" {
            return calendar.date(byAdding: .year, value: 1, to: calendar.startOfDay(for: now))
        }

        if let date = parseInNUnits(input, calendar: calendar, now: now) {
            return date
        }

        if let date = parseWeekday(input, calendar: calendar, now: now) {
            return date
        }

        // Try ISO date
        return isoDateFormatter.date(from: input)
    }

    // MARK: - "in N units"

    private static func parseInNUnits(_ input: String, calendar: Calendar, now: Date) -> Date? {
        let pattern = #"^in\s+(\d+)\s+(day|days|week|weeks|month|months|year|years)$"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: input, range: NSRange(input.startIndex..., in: input)),
              match.numberOfRanges == 3,
              let numRange = Range(match.range(at: 1), in: input),
              let unitRange = Range(match.range(at: 2), in: input),
              let num = Int(input[numRange]) else { return nil }

        let unit = String(input[unitRange])
        let start = calendar.startOfDay(for: now)
        switch unit {
        case "day", "days":
            return calendar.date(byAdding: .day, value: num, to: start)
        case "week", "weeks":
            return calendar.date(byAdding: .day, value: num * 7, to: start)
        case "month", "months":
            return calendar.date(byAdding: .month, value: num, to: start)
        case "year", "years":
            return calendar.date(byAdding: .year, value: num, to: start)
        default:
            return nil
        }
    }

    // MARK: - Weekday

    private static let weekdays: [(String, Int)] = [
        ("sunday", 1), ("sun", 1),
        ("monday", 2), ("mon", 2),
        ("tuesday", 3), ("tue", 3), ("tues", 3),
        ("wednesday", 4), ("wed", 4),
        ("thursday", 5), ("thu", 5), ("thurs", 5),
        ("friday", 6), ("fri", 6),
        ("saturday", 7), ("sat", 7),
    ]

    private static func parseWeekday(_ input: String, calendar: Calendar, now: Date) -> Date? {
        var dayName = input
        if dayName.hasPrefix("next ") { dayName = String(dayName.dropFirst(5)) }
        if dayName.hasPrefix("this ") { dayName = String(dayName.dropFirst(5)) }

        guard let targetWeekday = weekdays.first(where: { $0.0 == dayName })?.1 else { return nil }

        let currentWeekday = calendar.component(.weekday, from: now)
        var daysAhead = targetWeekday - currentWeekday
        if daysAhead <= 0 { daysAhead += 7 }

        return calendar.date(byAdding: .day, value: daysAhead, to: calendar.startOfDay(for: now))
    }

    // MARK: - Apply Time

    private static func applyTime(_ time: (hour: Int, minute: Int), to date: Date) -> Date? {
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: date)
        return calendar.date(bySettingHour: time.hour, minute: time.minute, second: 0, of: startOfDay)
    }
}
