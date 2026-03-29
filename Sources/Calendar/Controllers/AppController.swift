import Darwin
import Foundation
import CalendarKit

final class AppController {
    private let terminal = Terminal()
    private let state = AppState()
    private let store = EventKitCalendarStore()
    private lazy var renderer = Renderer(terminal: terminal)
    private var running = true

    func run() async throws {
        // Load config
        let config = UserConfig.load()
        if config.defaultView == "day" { state.viewMode = .day }
        state.resetDateRange()

        // Request access
        try await store.requestAccess()

        // Load initial data
        state.calendars = try await store.fetchCalendarsWithCounts(from: state.dateRangeStart, to: state.dateRangeEnd)

        if let defaultCal = config.defaultCalendar,
           let index = state.calendars.firstIndex(where: {
               $0.title.localizedCaseInsensitiveCompare(defaultCal) == .orderedSame || $0.id == defaultCal
           }) {
            state.currentCalendarIndex = index
        }

        if let selectedCal = state.selectedCalendar {
            state.events = try await store.fetchEvents(inCalendar: selectedCal.title, from: state.dateRangeStart, to: state.dateRangeEnd)
        }

        // Setup terminal
        terminal.enableRawMode()
        terminal.enterAlternateScreen()
        setupSignalHandlers()

        defer {
            terminal.leaveAlternateScreen()
            terminal.disableRawMode()
        }

        updateTerminalSize()
        renderer.render(state: state)

        // Main loop
        while running {
            if let key = terminal.readKey() {
                state.statusMessage = nil

                switch state.screen {
                case .main:
                    try await handleMainInput(key)
                case .create, .edit:
                    try await handleFormInput(key)
                case .createCalendar, .renameCalendar:
                    try await handleCalendarFormInput(key)
                case .filter:
                    handleFilterInput(key)
                case .sortMenu:
                    handleSortInput(key)
                case .confirmDelete:
                    try await handleConfirmDeleteInput(key)
                case .confirmDeleteCalendar:
                    try await handleConfirmDeleteCalendarInput(key)
                }

                updateTerminalSize()
                renderer.render(state: state)
            }
        }
    }

    // MARK: - Main Input

    private func handleMainInput(_ key: KeyPress) async throws {
        switch key {
        case .char("q"), .ctrlC, .ctrlD:
            running = false

        case .tab:
            state.activePanel = state.activePanel == .calendars ? .events : .calendars

        case .up, .char("k"):
            await navigateUp()

        case .down, .char("j"):
            await navigateDown()

        case .enter:
            if state.activePanel == .calendars {
                try await selectCurrentCalendar()
                state.activePanel = .events
                state.currentEventIndex = 0
                state.eventScrollOffset = 0
            }

        case .char("n"):
            if state.activePanel == .events {
                state.initCreateForm()
                state.screen = .create
            } else {
                state.initCreateCalendarForm()
                state.screen = .createCalendar
            }

        case .char("e"):
            if state.activePanel == .events, let event = state.selectedEvent {
                state.initEditForm(from: event)
                state.screen = .edit
            } else if state.activePanel == .calendars, let cal = state.selectedCalendar {
                state.initRenameCalendarForm(from: cal)
                state.screen = .renameCalendar
            }

        case .char("d"):
            if state.activePanel == .events, let event = state.selectedEvent {
                state.initDeleteConfirm(event: event)
                state.screen = .confirmDelete
            } else if state.activePanel == .calendars, let cal = state.selectedCalendar {
                state.initDeleteCalendarConfirm(cal: cal)
                state.screen = .confirmDeleteCalendar
            }

        case .char("["):
            if state.activePanel == .events {
                state.shiftDateRange(by: -state.viewMode.rangeDays)
                try await refreshCurrentCalendar()
            }

        case .char("]"):
            if state.activePanel == .events {
                state.shiftDateRange(by: state.viewMode.rangeDays)
                try await refreshCurrentCalendar()
            }

        case .char("w"):
            if state.activePanel == .events {
                state.viewMode.toggle()
                state.resetDateRange()
                try await refreshCurrentCalendar()
            }

        case .char("s"):
            if state.activePanel == .events {
                state.sortMenuIndex = SortField.allCases.firstIndex(of: state.sortField) ?? 0
                state.screen = .sortMenu
            }

        case .char("/"):
            if state.activePanel == .events {
                state.isFiltering = true
                state.filterText = ""
                state.currentEventIndex = 0
                state.eventScrollOffset = 0
                state.screen = .filter
            }

        case .left:
            if state.activePanel == .events {
                state.shiftDateRange(by: -state.viewMode.rangeDays)
                state.currentEventIndex = 0
                state.eventScrollOffset = 0
                await refreshCurrentCalendar()
            }

        case .right:
            if state.activePanel == .events {
                state.shiftDateRange(by: state.viewMode.rangeDays)
                state.currentEventIndex = 0
                state.eventScrollOffset = 0
                await refreshCurrentCalendar()
            }

        case .char("h"):
            if state.activePanel == .events { state.activePanel = .calendars }

        case .char("l"):
            if state.activePanel == .calendars { state.activePanel = .events }

        case .escape:
            if state.activePanel == .events {
                if state.isFiltering {
                    state.isFiltering = false
                    state.filterText = ""
                    state.currentEventIndex = 0
                    state.eventScrollOffset = 0
                } else {
                    state.activePanel = .calendars
                }
            }

        default:
            break
        }
    }

    // MARK: - Form Input (Create/Edit Event)

    private func handleFormInput(_ key: KeyPress) async throws {
        switch key {
        case .escape:
            state.screen = .main
            state.clearForm()

        case .tab:
            let fields = FormField.allCases
            if let currentIndex = fields.firstIndex(of: state.activeFormField) {
                state.activeFormField = fields[(currentIndex + 1) % fields.count]
            }

        case .enter:
            try await saveEventForm()

        default:
            if let input = state.formFields[state.activeFormField] {
                _ = input.handleKey(key)
            }
        }
    }

    // MARK: - Calendar Form Input

    private func handleCalendarFormInput(_ key: KeyPress) async throws {
        switch key {
        case .escape:
            state.screen = .main
            state.clearForm()

        case .enter:
            if state.screen == .renameCalendar {
                try await renameCurrentCalendar()
            } else {
                try await saveNewCalendar()
            }

        default:
            if let input = state.formFields[.title] { _ = input.handleKey(key) }
        }
    }

    // MARK: - Filter Input

    private func handleFilterInput(_ key: KeyPress) {
        switch key {
        case .escape:
            state.isFiltering = false
            state.filterText = ""
            state.currentEventIndex = 0
            state.eventScrollOffset = 0
            state.screen = .main

        case .enter:
            state.screen = .main

        case .backspace:
            if !state.filterText.isEmpty {
                state.filterText.removeLast()
                state.currentEventIndex = 0
                state.eventScrollOffset = 0
            }

        case .char(let ch):
            state.filterText.append(ch)
            state.currentEventIndex = 0
            state.eventScrollOffset = 0

        case .space:
            state.filterText.append(" ")
            state.currentEventIndex = 0
            state.eventScrollOffset = 0

        case .up:
            if state.currentEventIndex > 0 { state.currentEventIndex -= 1 }

        case .down:
            let count = state.filteredEvents.count
            if state.currentEventIndex < count - 1 { state.currentEventIndex += 1 }

        default:
            break
        }
    }

    // MARK: - Sort Input

    private func handleSortInput(_ key: KeyPress) {
        let fields = SortField.allCases
        switch key {
        case .escape:
            state.screen = .main

        case .up, .char("k"):
            if state.sortMenuIndex > 0 { state.sortMenuIndex -= 1 }

        case .down, .char("j"):
            if state.sortMenuIndex < fields.count - 1 { state.sortMenuIndex += 1 }

        case .enter:
            let selected = fields[state.sortMenuIndex]
            if selected == state.sortField {
                state.sortDirection.toggle()
            } else {
                state.sortField = selected
                state.sortDirection = .ascending
            }
            state.currentEventIndex = 0
            state.eventScrollOffset = 0
            state.screen = .main

        default:
            break
        }
    }

    // MARK: - Confirm Delete

    private func handleConfirmDeleteInput(_ key: KeyPress) async throws {
        if state.deleteTargetIsRecurring {
            switch key {
            case .char("t"):
                try await deleteCurrentEvent(span: .thisEvent)
                state.screen = .main
            case .char("f"):
                try await deleteCurrentEvent(span: .futureEvents)
                state.screen = .main
            case .escape:
                state.screen = .main
                state.clearForm()
            default: break
            }
        } else {
            switch key {
            case .char("y"):
                try await deleteCurrentEvent(span: .thisEvent)
                state.screen = .main
            case .char("n"), .escape:
                state.screen = .main
                state.clearForm()
            default: break
            }
        }
    }

    private func handleConfirmDeleteCalendarInput(_ key: KeyPress) async throws {
        switch key {
        case .char("y"):
            try await deleteCurrentCalendar()
            state.screen = .main
        case .char("n"), .escape:
            state.screen = .main
            state.clearForm()
        default: break
        }
    }

    // MARK: - Navigation

    private func navigateUp() async {
        switch state.activePanel {
        case .calendars:
            if state.currentCalendarIndex > 0 {
                state.currentCalendarIndex -= 1
                adjustCalendarScroll()
                try? await selectCurrentCalendar()
            }
        case .events:
            if state.currentEventIndex > 0 {
                state.currentEventIndex -= 1
                adjustEventScroll()
            }
        }
    }

    private func navigateDown() async {
        switch state.activePanel {
        case .calendars:
            if state.currentCalendarIndex < state.calendars.count - 1 {
                state.currentCalendarIndex += 1
                adjustCalendarScroll()
                try? await selectCurrentCalendar()
            }
        case .events:
            let count = state.filteredEvents.count
            if state.currentEventIndex < count - 1 {
                state.currentEventIndex += 1
                adjustEventScroll()
            }
        }
    }

    private func adjustCalendarScroll() {
        let layout = Layout(width: state.terminalWidth, height: state.terminalHeight)
        let visibleRows = layout.contentHeight - 2
        if state.currentCalendarIndex < state.calendarScrollOffset {
            state.calendarScrollOffset = state.currentCalendarIndex
        } else if state.currentCalendarIndex >= state.calendarScrollOffset + visibleRows {
            state.calendarScrollOffset = state.currentCalendarIndex - visibleRows + 1
        }
    }

    private func adjustEventScroll() {
        let layout = Layout(width: state.terminalWidth, height: state.terminalHeight)
        let visibleRows = layout.contentHeight - 3 // header + separator + date range bar
        let filterRows = state.isFiltering ? 1 : 0
        let available = visibleRows - filterRows

        // Use line-based scrolling to account for day header rows
        let lineIndex = EventPanel.lineIndexForEvent(
            eventIndex: state.currentEventIndex,
            events: state.filteredEvents
        )

        // Account for overflow indicators stealing rows
        let effectiveVisible = available - 2 // worst case: both top and bottom indicators

        if lineIndex < state.eventScrollOffset {
            state.eventScrollOffset = max(0, lineIndex - 1) // show day header above
        } else if lineIndex >= state.eventScrollOffset + effectiveVisible {
            state.eventScrollOffset = lineIndex - effectiveVisible + 1
        }
    }

    // MARK: - Data Actions

    private func selectCurrentCalendar() async throws {
        guard let cal = state.selectedCalendar else { return }
        do {
            state.events = try await store.fetchEvents(inCalendar: cal.title, from: state.dateRangeStart, to: state.dateRangeEnd)
            state.currentEventIndex = 0
            state.eventScrollOffset = 0
        } catch {
            state.statusMessage = "Failed to load events: \(error.localizedDescription)"
            state.statusIsError = true
        }
    }

    private func saveEventForm() async throws {
        guard let titleInput = state.formFields[.title], !titleInput.text.isEmpty else {
            state.statusMessage = "Title is required"
            state.statusIsError = true
            return
        }
        guard let calName = state.selectedCalendar?.title else {
            state.statusMessage = "No calendar selected"
            state.statusIsError = true
            return
        }

        let title = titleInput.text
        let startStr = state.formFields[.startDate]?.text ?? ""
        let endStr = state.formFields[.endDate]?.text ?? ""
        let allDayStr = state.formFields[.allDay]?.text ?? ""
        let location = state.formFields[.location]?.text
        let recurrenceStr = state.formFields[.recurrence]?.text ?? ""
        let notes = state.formFields[.notes]?.text

        guard let startDate = DateTimeParser.parse(startStr) else {
            state.statusMessage = "Invalid start date"
            state.statusIsError = true
            state.activeFormField = .startDate
            return
        }

        let isAllDay = allDayStr.lowercased() == "yes" || allDayStr.lowercased() == "y"
        let endDate: Date
        if isAllDay {
            endDate = Foundation.Calendar.current.date(byAdding: .day, value: 1, to: Foundation.Calendar.current.startOfDay(for: startDate))!
        } else if let parsed = DateTimeParser.parse(endStr) {
            endDate = parsed
        } else {
            endDate = startDate.addingTimeInterval(3600)
        }

        var recurrence: RecurrenceInfo?
        var clearRecurrence = false
        if !recurrenceStr.isEmpty {
            if let freq = RecurrenceFrequency(rawValue: recurrenceStr.lowercased()) {
                recurrence = RecurrenceInfo(frequency: freq)
            } else {
                state.statusMessage = "Invalid repeat. Use daily, weekly, monthly, or yearly"
                state.statusIsError = true
                state.activeFormField = .recurrence
                return
            }
        } else if state.screen == .edit {
            clearRecurrence = true
        }

        do {
            if let editId = state.editingEventId {
                _ = try await store.updateEvent(
                    id: editId, title: title, startDate: startDate, endDate: endDate,
                    isAllDay: isAllDay, location: location?.isEmpty == true ? nil : location,
                    clearLocation: location?.isEmpty == true,
                    notes: notes?.isEmpty == true ? nil : notes,
                    recurrence: recurrence, clearRecurrence: clearRecurrence
                )
                state.statusMessage = "Updated '\(title)'"
            } else {
                _ = try await store.createEvent(
                    title: title, inCalendar: calName,
                    startDate: startDate, endDate: endDate, isAllDay: isAllDay,
                    location: location?.isEmpty == true ? nil : location,
                    notes: notes?.isEmpty == true ? nil : notes,
                    recurrence: recurrence
                )
                state.statusMessage = "Created '\(title)'"
            }
            state.statusIsError = false
            state.screen = .main
            state.clearForm()
            await refreshCurrentCalendar()
        } catch {
            state.statusMessage = "Failed: \(error.localizedDescription)"
            state.statusIsError = true
        }
    }

    private func saveNewCalendar() async throws {
        guard let nameInput = state.formFields[.title], !nameInput.text.isEmpty else {
            state.statusMessage = "Calendar name is required"
            state.statusIsError = true
            return
        }

        do {
            _ = try await store.createCalendar(name: nameInput.text)
            state.calendars = try await store.fetchCalendarsWithCounts(from: state.dateRangeStart, to: state.dateRangeEnd)
            state.statusMessage = "Created calendar '\(nameInput.text)'"
            state.statusIsError = false
            state.screen = .main
            state.clearForm()
        } catch {
            state.statusMessage = "Failed: \(error.localizedDescription)"
            state.statusIsError = true
        }
    }

    private func renameCurrentCalendar() async throws {
        guard let nameInput = state.formFields[.title], !nameInput.text.isEmpty else {
            state.statusMessage = "Calendar name is required"
            state.statusIsError = true
            return
        }
        guard let cal = state.selectedCalendar else { return }

        do {
            _ = try await store.renameCalendar(oldName: cal.title, newName: nameInput.text)
            state.calendars = try await store.fetchCalendarsWithCounts(from: state.dateRangeStart, to: state.dateRangeEnd)
            state.statusMessage = "Renamed to '\(nameInput.text)'"
            state.statusIsError = false
            state.screen = .main
            state.clearForm()
        } catch {
            state.statusMessage = "Failed: \(error.localizedDescription)"
            state.statusIsError = true
        }
    }

    private func deleteCurrentEvent(span: EventDeleteSpan) async throws {
        guard let id = state.deleteTargetId, let title = state.deleteTarget else { return }

        do {
            try await store.deleteEvent(id: id, span: span)
            state.statusMessage = "Deleted '\(title)'"
            state.statusIsError = false
            state.clearForm()
            await refreshCurrentCalendar()
            let count = state.filteredEvents.count
            if state.currentEventIndex >= count && count > 0 {
                state.currentEventIndex = count - 1
            }
        } catch {
            state.statusMessage = "Failed: \(error.localizedDescription)"
            state.statusIsError = true
            state.clearForm()
        }
    }

    private func deleteCurrentCalendar() async throws {
        guard let title = state.deleteTarget else { return }

        do {
            try await store.deleteCalendar(name: title)
            state.calendars = try await store.fetchCalendarsWithCounts(from: state.dateRangeStart, to: state.dateRangeEnd)
            state.statusMessage = "Deleted calendar '\(title)'"
            state.statusIsError = false
            state.clearForm()
            if state.currentCalendarIndex >= state.calendars.count && state.calendars.count > 0 {
                state.currentCalendarIndex = state.calendars.count - 1
            }
            if let cal = state.selectedCalendar {
                state.events = (try? await store.fetchEvents(inCalendar: cal.title, from: state.dateRangeStart, to: state.dateRangeEnd)) ?? []
            } else {
                state.events = []
            }
            state.currentEventIndex = 0
            state.eventScrollOffset = 0
        } catch {
            state.statusMessage = "Failed: \(error.localizedDescription)"
            state.statusIsError = true
            state.clearForm()
        }
    }

    private func refreshCurrentCalendar() async {
        if let cal = state.selectedCalendar {
            state.events = (try? await store.fetchEvents(inCalendar: cal.title, from: state.dateRangeStart, to: state.dateRangeEnd)) ?? []
            state.calendars = (try? await store.fetchCalendarsWithCounts(from: state.dateRangeStart, to: state.dateRangeEnd)) ?? state.calendars
        }
    }

    // MARK: - Helpers

    private func updateTerminalSize() {
        let size = terminal.getSize()
        state.terminalWidth = size.width
        state.terminalHeight = size.height
    }

    private func setupSignalHandlers() {
        signal(SIGWINCH) { _ in }
        signal(SIGINT) { _ in }

        let cleanup: @convention(c) (Int32) -> Void = { sig in
            var original = termios()
            tcgetattr(STDIN_FILENO, &original)
            original.c_lflag |= UInt(ECHO | ICANON)
            tcsetattr(STDIN_FILENO, TCSAFLUSH, &original)
            let leaveAlt = "\u{1b}[?25h\u{1b}[?1049l"
            _ = Darwin.write(STDOUT_FILENO, leaveAlt, leaveAlt.utf8.count)
            signal(sig, SIG_DFL)
            raise(sig)
        }
        signal(SIGHUP, cleanup)
        signal(SIGTERM, cleanup)
    }
}
