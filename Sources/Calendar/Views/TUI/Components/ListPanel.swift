import CalendarKit

enum ListPanel {
    static func render(
        state: AppState,
        startRow: Int,
        startCol: Int,
        width: Int,
        height: Int
    ) -> [String] {
        var lines: [String] = []

        let headerStyle = state.activePanel == .calendars ? Theme.accent : Theme.brandGray
        let header = Theme.padRight(" \(headerStyle)\(Theme.bold)CALENDARS\(Theme.reset)", width: width)
        lines.append(header)

        lines.append(Theme.dim + Theme.horizontalLine(width: width) + Theme.reset)

        let availableRows = height - 2
        let cals = state.calendars

        let maxScroll = max(0, cals.count - availableRows)
        let scrollOffset = min(state.calendarScrollOffset, maxScroll)

        let showTopOverflow = scrollOffset > 0
        let showBottomOverflow = scrollOffset + availableRows < cals.count
        let contentRows = availableRows - (showTopOverflow ? 1 : 0) - (showBottomOverflow ? 1 : 0)

        if showTopOverflow {
            lines.append(Theme.padRight(" \(Theme.dim)\u{25B2} \(scrollOffset) more\(Theme.reset)", width: width))
        }

        for i in 0..<contentRows {
            let calIndex = i + scrollOffset
            guard calIndex < cals.count else {
                lines.append(String(repeating: " ", count: width))
                continue
            }

            let cal = cals[calIndex]
            let isSelected = calIndex == state.currentCalendarIndex
            let isActivePanel = state.activePanel == .calendars

            let countStr = "(\(cal.eventCount))"
            let maxTitleWidth = width - countStr.count - 4
            let title = Theme.truncate(cal.title, maxWidth: maxTitleWidth)
            let indicator = (isSelected && isActivePanel) ? Theme.arrowRight : " "

            var line = " \(indicator) \(Theme.padRight(title, width: maxTitleWidth)) \(countStr)"
            line = Theme.padRight(line, width: width)

            if isSelected && isActivePanel {
                line = "\(Theme.selected)\(line)\(Theme.reset)"
            } else if isSelected {
                line = "\(Theme.accent)\(line)\(Theme.reset)"
            }

            lines.append(line)
        }

        if showBottomOverflow {
            let remaining = cals.count - scrollOffset - contentRows
            lines.append(Theme.padRight(" \(Theme.dim)\u{25BC} \(remaining) more\(Theme.reset)", width: width))
        }

        while lines.count < height {
            lines.append(String(repeating: " ", count: width))
        }

        return lines
    }
}
