enum HotkeyBar {
    static func renderContent(state: AppState, width: Int) -> String {
        let keys: String
        switch state.screen {
        case .main:
            switch state.activePanel {
            case .calendars:
                keys = compactKeys([
                    ("j/k", "Nav"), ("Enter", "Sel"), ("n", "New"),
                    ("e", "Rename"), ("d", "Del"), ("Tab", "Switch"), ("q", "Quit"),
                ], width: width)
            case .events:
                keys = compactKeys([
                    ("j/k", "Nav"), ("\u{2190}/\u{2192}", "Date"), ("w", "View"),
                    ("n", "New"), ("e", "Edit"), ("d", "Del"),
                    ("/", "Filter"), ("s", "Sort"), ("Tab", "Cal"), ("q", "Quit"),
                ], width: width)
            }
        case .filter:
            keys = " Type to filter  [Enter] Accept  [Esc] Clear"
        case .sortMenu:
            keys = " [j/k] Navigate  [Enter] Select  [Esc] Cancel"
        case .create, .edit, .createCalendar, .renameCalendar:
            keys = " [Enter] Save  [Esc] Cancel  [Tab] Next Field"
        case .confirmDelete:
            if state.deleteTargetIsRecurring {
                keys = " [t] This event  [f] Future events  [Esc] Cancel"
            } else {
                keys = " [y] Yes, delete  [n/Esc] Cancel"
            }
        case .confirmDeleteCalendar:
            keys = " [y] Yes, delete  [n/Esc] Cancel"
        }
        return keys
    }

    private static func compactKeys(_ bindings: [(key: String, label: String)], width: Int) -> String {
        let fb = Theme.footerBg
        let full = " " + bindings.map { "\(Theme.bold)\($0.key)\(Theme.reset)\(fb) \($0.label)" }.joined(separator: "  ")
        let fullVisible = Theme.stripAnsi(full).count
        if fullVisible <= width { return full }

        let compact = " " + bindings.map { "\(Theme.bold)\($0.key)\(Theme.reset)\(fb)\($0.label)" }.joined(separator: " ")
        let compactVisible = Theme.stripAnsi(compact).count
        if compactVisible <= width { return compact }

        return String(compact.prefix(width - 1)) + "\u{2026}"
    }
}
