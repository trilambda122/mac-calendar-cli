import CalendarKit

enum Breadcrumb {
    static func renderContent(state: AppState, width: Int) -> String {
        var path = "Calendar"
        if let cal = state.selectedCalendar {
            path += " \(Theme.dim)>\(Theme.reset) \(Theme.accent)\(cal.title)\(Theme.reset)"
        }

        let rightText = "[?] Help  [q] Quit"
        let pathVisible = Theme.stripAnsi(path).count
        let gap = max(1, width - pathVisible - rightText.count)
        return "\(path)\(String(repeating: " ", count: gap))\(Theme.dim)\(rightText)\(Theme.reset)"
    }
}
