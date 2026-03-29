import Foundation
import CalendarKit

enum EventPanel {
    static func render(
        state: AppState,
        startRow: Int,
        startCol: Int,
        width: Int,
        height: Int
    ) -> [String] {
        var lines: [String] = []

        // Header with right-aligned sort indicator
        let headerStyle = state.activePanel == .events ? Theme.accent : Theme.brandGray
        let calName = state.selectedCalendar?.title ?? "No Calendar Selected"
        let leftHeader = " \(headerStyle)\(Theme.bold)EVENTS\(Theme.reset) \(Theme.dim)(\(calName))\(Theme.reset)"
        let sortLabel = "\(state.sortDirection.label) \(state.sortField.label) "
        let leftVisible = Theme.stripAnsi(leftHeader).count
        let gap = max(1, width - leftVisible - sortLabel.count)
        lines.append("\(leftHeader)\(String(repeating: " ", count: gap))\(Theme.dim)\(sortLabel)\(Theme.reset)")

        // Separator
        lines.append(Theme.dim + Theme.horizontalLine(width: width) + Theme.reset)

        // Date range bar
        lines.append(DateRangeBar.render(state: state, width: width))

        // Filter bar
        var filterBarRows = 0
        if state.isFiltering {
            let cursor = state.screen == .filter ? "\(Theme.reverse) \(Theme.reset)" : ""
            let filterDisplay = state.filterText.isEmpty
                ? "\(Theme.dim)type to filter\(Theme.reset)\(cursor)"
                : "\(state.filterText)\(cursor)"
            lines.append(Theme.padRight(" \(Theme.accent)/\(Theme.reset) \(filterDisplay)", width: width))
            filterBarRows = 1
        }

        let availableRows = height - 3 - filterBarRows // header + separator + date range bar
        let events = state.filteredEvents

        if events.isEmpty {
            let emptyRows = availableRows
            let centerRow = emptyRows / 2
            for i in 0..<emptyRows {
                if i == centerRow - 1 {
                    let msg = state.isFiltering && !state.filterText.isEmpty ? "No matches" : "No events in this period"
                    let padLeft = max(0, (width - msg.count) / 2)
                    lines.append(Theme.padRight("\(String(repeating: " ", count: padLeft))\(Theme.dim)\(msg)\(Theme.reset)", width: width))
                } else if i == centerRow && !state.isFiltering {
                    let hint = "Press [n] to create one"
                    let padLeft = max(0, (width - hint.count) / 2)
                    lines.append(Theme.padRight("\(String(repeating: " ", count: padLeft))\(Theme.dim)\(hint)\(Theme.reset)", width: width))
                } else {
                    lines.append(String(repeating: " ", count: width))
                }
            }
            return lines
        }

        // Build day-grouped lines
        let dayLines = buildDayGroupedLines(events: events, state: state, width: width)

        let scrollOffset = min(state.eventScrollOffset, max(0, dayLines.count - 1))

        // Determine overflow indicators and content rows iteratively
        // (top/bottom indicators steal rows, so we recalculate)
        let showTopOverflow = scrollOffset > 0
        let topIndicatorRows = showTopOverflow ? 1 : 0
        let remainingAfterTop = availableRows - topIndicatorRows
        let visibleFromScroll = dayLines.count - scrollOffset
        let showBottomOverflow = visibleFromScroll > remainingAfterTop
        let bottomIndicatorRows = showBottomOverflow ? 1 : 0
        let contentRows = remainingAfterTop - bottomIndicatorRows

        if showTopOverflow {
            lines.append(Theme.padRight(" \(Theme.dim)\u{25B2} \(scrollOffset) more\(Theme.reset)", width: width))
        }

        for i in 0..<contentRows {
            let lineIndex = i + scrollOffset
            guard lineIndex < dayLines.count else {
                lines.append(String(repeating: " ", count: width))
                continue
            }
            lines.append(dayLines[lineIndex].content)
        }

        if showBottomOverflow {
            let remaining = dayLines.count - scrollOffset - contentRows
            lines.append(Theme.padRight(" \(Theme.dim)\u{25BC} \(remaining) more\(Theme.reset)", width: width))
        }

        while lines.count < height {
            lines.append(String(repeating: " ", count: width))
        }

        return lines
    }

    /// Compute the line index in the day-grouped view for a given flat event index.
    static func lineIndexForEvent(eventIndex: Int, events: [CalendarEvent]) -> Int {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: events) { event in
            calendar.startOfDay(for: event.startDate)
        }
        let sortedDays = grouped.keys.sorted()

        var lineIndex = 0
        var globalEventIndex = 0

        for day in sortedDays {
            lineIndex += 1 // day header
            let dayEvents = grouped[day]!.sorted { $0.startDate < $1.startDate }
            for _ in dayEvents {
                if globalEventIndex == eventIndex {
                    return lineIndex
                }
                lineIndex += 1
                globalEventIndex += 1
            }
        }
        return lineIndex
    }

    // MARK: - Day Grouping

    struct DayLine {
        let content: String
        let eventIndex: Int? // nil for day headers
    }

    private static func buildDayGroupedLines(events: [CalendarEvent], state: AppState, width: Int) -> [DayLine] {
        let calendar = Calendar.current
        var lines: [DayLine] = []

        // Group by day
        let grouped = Dictionary(grouping: events) { event in
            calendar.startOfDay(for: event.startDate)
        }
        let sortedDays = grouped.keys.sorted()

        // Map event indices for selection tracking
        var globalEventIndex = 0

        for day in sortedDays {
            // Day header
            let dayHeader = DateTimeFormatters.formatDayHeader(day)
            let headerLine = Theme.padRight(" \(Theme.bold)\(dayHeader)\(Theme.reset)", width: width)
            lines.append(DayLine(content: headerLine, eventIndex: nil))

            let dayEvents = grouped[day]!.sorted { $0.startDate < $1.startDate }
            for event in dayEvents {
                let isSelected = globalEventIndex == state.currentEventIndex
                let isActivePanel = state.activePanel == .events

                // Time column
                let timeStr: String
                if event.isAllDay {
                    timeStr = "All day    "
                } else {
                    timeStr = Theme.padRight(DateTimeFormatters.formatTimeRange(event.startDate, event.endDate), width: 11)
                }

                // Title
                let recurStr = event.isRecurring ? " \u{21BB}" : ""
                let locStr = event.location != nil ? " \(Theme.dim)\u{1F4CD}\(Theme.reset)" : ""
                let fixedWidth = 4 + 11 + 1 + Theme.stripAnsi(recurStr).count + Theme.stripAnsi(locStr).count + 1
                let maxTitleWidth = max(10, width - fixedWidth)
                let title = Theme.truncate(Theme.sanitize(event.title), maxWidth: maxTitleWidth)

                var line = "   \(Theme.dim)\(timeStr)\(Theme.reset) \(Theme.padRight(title, width: maxTitleWidth))\(recurStr)\(locStr)"
                line = Theme.padRight(line, width: width)

                if isSelected && isActivePanel {
                    line = "\(Theme.selected)\(line)\(Theme.reset)"
                }

                lines.append(DayLine(content: line, eventIndex: globalEventIndex))
                globalEventIndex += 1
            }
        }

        return lines
    }
}
