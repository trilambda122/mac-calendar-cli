enum Screen {
    case main
    case filter
    case sortMenu
    case create
    case edit
    case confirmDelete
    case createCalendar
    case renameCalendar
    case confirmDeleteCalendar
}

enum Panel {
    case calendars
    case events
}

enum ViewMode: String {
    case day
    case week

    mutating func toggle() {
        self = self == .day ? .week : .day
    }

    var rangeDays: Int {
        switch self {
        case .day: return 1
        case .week: return 7
        }
    }

    var label: String {
        switch self {
        case .day: return "Day"
        case .week: return "Week"
        }
    }
}
