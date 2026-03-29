import CalendarKit

enum ModalOverlay {
    static func renderForm(
        state: AppState,
        title: String,
        fields: [FormField],
        width: Int,
        height: Int
    ) -> [(row: Int, col: Int, content: String)] {
        let modalWidth = min(60, width - 4)
        let modalHeight = fields.count * 2 + 5
        let startRow = max(1, (height - modalHeight) / 2)
        let startCol = (width - modalWidth) / 2

        var lines: [(row: Int, col: Int, content: String)] = []
        var row = startRow

        lines.append((row, startCol, "\(Theme.accent)\(Theme.topLeft)\(String(repeating: Theme.horizontal, count: modalWidth - 2))\(Theme.topRight)\(Theme.reset)"))
        row += 1

        let titlePadded = Theme.padRight(" \(Theme.bold)\(title)\(Theme.reset)", width: modalWidth - 2)
        lines.append((row, startCol, "\(Theme.accent)\(Theme.vertical)\(Theme.reset)\(titlePadded)\(Theme.accent)\(Theme.vertical)\(Theme.reset)"))
        row += 1

        lines.append((row, startCol, "\(Theme.accent)\(Theme.teeRight)\(String(repeating: Theme.horizontal, count: modalWidth - 2))\(Theme.teeLeft)\(Theme.reset)"))
        row += 1

        let fieldWidth = modalWidth - 4
        for field in fields {
            guard let input = state.formFields[field] else { continue }
            let isFocused = state.activeFormField == field
            let rendered = input.render(width: fieldWidth, isFocused: isFocused)
            let padded = Theme.padRight(" \(rendered)", width: modalWidth - 2)
            lines.append((row, startCol, "\(Theme.accent)\(Theme.vertical)\(Theme.reset)\(padded)\(Theme.accent)\(Theme.vertical)\(Theme.reset)"))
            row += 1

            let emptyLine = String(repeating: " ", count: modalWidth - 2)
            lines.append((row, startCol, "\(Theme.accent)\(Theme.vertical)\(Theme.reset)\(emptyLine)\(Theme.accent)\(Theme.vertical)\(Theme.reset)"))
            row += 1
        }

        let actions = " [Enter] Save   [Esc] Cancel   [Tab] Next Field"
        let actionsPadded = Theme.padRight(actions, width: modalWidth - 2)
        lines.append((row, startCol, "\(Theme.accent)\(Theme.vertical)\(Theme.reset)\(Theme.dim)\(actionsPadded)\(Theme.reset)\(Theme.accent)\(Theme.vertical)\(Theme.reset)"))
        row += 1

        lines.append((row, startCol, "\(Theme.accent)\(Theme.bottomLeft)\(String(repeating: Theme.horizontal, count: modalWidth - 2))\(Theme.bottomRight)\(Theme.reset)"))

        return lines
    }

    static func renderConfirmDelete(
        state: AppState,
        width: Int,
        height: Int
    ) -> [(row: Int, col: Int, content: String)] {
        let title = state.deleteTarget ?? "this event"
        let isRecurring = state.deleteTargetIsRecurring
        let modalWidth = min(50, width - 4)
        let modalHeight = isRecurring ? 9 : 7
        let startRow = max(1, (height - modalHeight) / 2)
        let startCol = (width - modalWidth) / 2

        var lines: [(row: Int, col: Int, content: String)] = []
        var row = startRow
        let br = Theme.brandRed

        lines.append((row, startCol, "\(br)\(Theme.topLeft)\(String(repeating: Theme.horizontal, count: modalWidth - 2))\(Theme.topRight)\(Theme.reset)"))
        row += 1

        let titleLine = Theme.padRight(" \(Theme.bold)Delete Event?\(Theme.reset)", width: modalWidth - 2)
        lines.append((row, startCol, "\(br)\(Theme.vertical)\(Theme.reset)\(titleLine)\(br)\(Theme.vertical)\(Theme.reset)"))
        row += 1

        lines.append((row, startCol, "\(br)\(Theme.teeRight)\(String(repeating: Theme.horizontal, count: modalWidth - 2))\(Theme.teeLeft)\(Theme.reset)"))
        row += 1

        let truncatedTitle = Theme.truncate(title, maxWidth: modalWidth - 6)
        let msgLine = Theme.padRight(" \"\(truncatedTitle)\"", width: modalWidth - 2)
        lines.append((row, startCol, "\(br)\(Theme.vertical)\(Theme.reset)\(msgLine)\(br)\(Theme.vertical)\(Theme.reset)"))
        row += 1

        let emptyLine = String(repeating: " ", count: modalWidth - 2)
        lines.append((row, startCol, "\(br)\(Theme.vertical)\(Theme.reset)\(emptyLine)\(br)\(Theme.vertical)\(Theme.reset)"))
        row += 1

        if isRecurring {
            let recurNote = Theme.padRight(" This is a recurring event.", width: modalWidth - 2)
            lines.append((row, startCol, "\(br)\(Theme.vertical)\(Theme.reset)\(recurNote)\(br)\(Theme.vertical)\(Theme.reset)"))
            row += 1

            let actions = Theme.padRight(" [t] This only  [f] Future events  [Esc] Cancel", width: modalWidth - 2)
            lines.append((row, startCol, "\(br)\(Theme.vertical)\(Theme.reset)\(Theme.dim)\(actions)\(Theme.reset)\(br)\(Theme.vertical)\(Theme.reset)"))
        } else {
            let actions = Theme.padRight(" [y] Yes, delete   [n/Esc] Cancel", width: modalWidth - 2)
            lines.append((row, startCol, "\(br)\(Theme.vertical)\(Theme.reset)\(Theme.dim)\(actions)\(Theme.reset)\(br)\(Theme.vertical)\(Theme.reset)"))
        }
        row += 1

        lines.append((row, startCol, "\(br)\(Theme.bottomLeft)\(String(repeating: Theme.horizontal, count: modalWidth - 2))\(Theme.bottomRight)\(Theme.reset)"))

        return lines
    }

    static func renderConfirmDeleteCalendar(
        state: AppState,
        width: Int,
        height: Int
    ) -> [(row: Int, col: Int, content: String)] {
        let title = state.deleteTarget ?? "this calendar"
        let modalWidth = min(50, width - 4)
        let startRow = max(1, (height - 8) / 2)
        let startCol = (width - modalWidth) / 2

        var lines: [(row: Int, col: Int, content: String)] = []
        var row = startRow
        let br = Theme.brandRed

        lines.append((row, startCol, "\(br)\(Theme.topLeft)\(String(repeating: Theme.horizontal, count: modalWidth - 2))\(Theme.topRight)\(Theme.reset)"))
        row += 1

        let titleLine = Theme.padRight(" \(Theme.bold)Delete Calendar?\(Theme.reset)", width: modalWidth - 2)
        lines.append((row, startCol, "\(br)\(Theme.vertical)\(Theme.reset)\(titleLine)\(br)\(Theme.vertical)\(Theme.reset)"))
        row += 1

        lines.append((row, startCol, "\(br)\(Theme.teeRight)\(String(repeating: Theme.horizontal, count: modalWidth - 2))\(Theme.teeLeft)\(Theme.reset)"))
        row += 1

        let truncatedTitle = Theme.truncate(title, maxWidth: modalWidth - 6)
        lines.append((row, startCol, "\(br)\(Theme.vertical)\(Theme.reset)\(Theme.padRight(" \"\(truncatedTitle)\"", width: modalWidth - 2))\(br)\(Theme.vertical)\(Theme.reset)"))
        row += 1

        let warnLine = Theme.padRight(" \(Theme.bold)All events in this calendar will be deleted!\(Theme.reset)", width: modalWidth - 2)
        lines.append((row, startCol, "\(br)\(Theme.vertical)\(Theme.reset)\(warnLine)\(br)\(Theme.vertical)\(Theme.reset)"))
        row += 1

        let emptyLine = String(repeating: " ", count: modalWidth - 2)
        lines.append((row, startCol, "\(br)\(Theme.vertical)\(Theme.reset)\(emptyLine)\(br)\(Theme.vertical)\(Theme.reset)"))
        row += 1

        let actions = Theme.padRight(" [y] Yes, delete   [n/Esc] Cancel", width: modalWidth - 2)
        lines.append((row, startCol, "\(br)\(Theme.vertical)\(Theme.reset)\(Theme.dim)\(actions)\(Theme.reset)\(br)\(Theme.vertical)\(Theme.reset)"))
        row += 1

        lines.append((row, startCol, "\(br)\(Theme.bottomLeft)\(String(repeating: Theme.horizontal, count: modalWidth - 2))\(Theme.bottomRight)\(Theme.reset)"))

        return lines
    }

    static func renderSortMenu(
        state: AppState,
        width: Int,
        height: Int
    ) -> [(row: Int, col: Int, content: String)] {
        let modalWidth = min(35, width - 4)
        let fields = SortField.allCases
        let modalHeight = fields.count + 5
        let startRow = max(1, (height - modalHeight) / 2)
        let startCol = (width - modalWidth) / 2

        var lines: [(row: Int, col: Int, content: String)] = []
        var row = startRow

        lines.append((row, startCol, "\(Theme.accent)\(Theme.topLeft)\(String(repeating: Theme.horizontal, count: modalWidth - 2))\(Theme.topRight)\(Theme.reset)"))
        row += 1

        let titleLine = Theme.padRight(" \(Theme.bold)Sort By\(Theme.reset)", width: modalWidth - 2)
        lines.append((row, startCol, "\(Theme.accent)\(Theme.vertical)\(Theme.reset)\(titleLine)\(Theme.accent)\(Theme.vertical)\(Theme.reset)"))
        row += 1

        lines.append((row, startCol, "\(Theme.accent)\(Theme.teeRight)\(String(repeating: Theme.horizontal, count: modalWidth - 2))\(Theme.teeLeft)\(Theme.reset)"))
        row += 1

        for (i, field) in fields.enumerated() {
            let isSelected = i == state.sortMenuIndex
            let isCurrent = field == state.sortField
            let indicator = isCurrent ? " \(state.sortDirection.label) " : "   "
            var optionLine = " \(indicator) \(field.label)"
            optionLine = Theme.padRight(optionLine, width: modalWidth - 2)

            if isSelected {
                optionLine = "\(Theme.selected)\(optionLine)\(Theme.reset)"
            } else if isCurrent {
                optionLine = "\(Theme.accent)\(optionLine)\(Theme.reset)"
            }

            lines.append((row, startCol, "\(Theme.accent)\(Theme.vertical)\(Theme.reset)\(optionLine)\(Theme.accent)\(Theme.vertical)\(Theme.reset)"))
            row += 1
        }

        let emptyLine = String(repeating: " ", count: modalWidth - 2)
        lines.append((row, startCol, "\(Theme.accent)\(Theme.vertical)\(Theme.reset)\(emptyLine)\(Theme.accent)\(Theme.vertical)\(Theme.reset)"))
        row += 1

        let actions = Theme.padRight(" [Enter] Select  [Esc] Cancel", width: modalWidth - 2)
        lines.append((row, startCol, "\(Theme.accent)\(Theme.vertical)\(Theme.reset)\(Theme.dim)\(actions)\(Theme.reset)\(Theme.accent)\(Theme.vertical)\(Theme.reset)"))
        row += 1

        lines.append((row, startCol, "\(Theme.accent)\(Theme.bottomLeft)\(String(repeating: Theme.horizontal, count: modalWidth - 2))\(Theme.bottomRight)\(Theme.reset)"))

        return lines
    }
}
