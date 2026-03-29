import CalendarKit

struct Layout {
    let totalWidth: Int
    let totalHeight: Int
    let innerWidth: Int
    let listPanelWidth: Int
    let eventPanelWidth: Int
    let contentHeight: Int
    let headerRow: Int = 0
    let panelHeaderRow: Int = 1
    let contentStartRow: Int = 2
    let statusRow: Int
    let footerRow: Int
    let bottomBorderRow: Int

    init(width: Int, height: Int) {
        self.totalWidth = width
        self.totalHeight = height
        self.innerWidth = width - 2
        self.listPanelWidth = max(18, min(38, Int(Double(innerWidth) * 0.3)))
        self.eventPanelWidth = innerWidth - listPanelWidth - 1
        self.contentHeight = max(1, height - 7)
        self.statusRow = height - 4
        self.footerRow = height - 2
        self.bottomBorderRow = height - 1
    }
}

final class Renderer {
    private let terminal: Terminal

    init(terminal: Terminal) {
        self.terminal = terminal
    }

    func render(state: AppState) {
        let layout = Layout(width: state.terminalWidth, height: state.terminalHeight)
        let T = Theme.self
        let chrome = T.brandGray
        let rst = T.reset

        terminal.hideCursor()

        // ── Top border with breadcrumb ──
        let breadcrumb = Breadcrumb.renderContent(state: state, width: layout.innerWidth - 2)
        terminal.moveTo(row: 0, col: 0)
        terminal.write("\(chrome)\(T.topLeft)\(T.horizontal) \(rst)\(breadcrumb)\(chrome) ")
        let usedBreadcrumb = Theme.stripAnsi(breadcrumb).count + 4
        let remainingTop = max(0, layout.totalWidth - usedBreadcrumb - 1)
        terminal.write(String(repeating: T.horizontal, count: remainingTop))
        terminal.write("\(T.topRight)\(rst)")

        // ── Panel header separator ──
        terminal.moveTo(row: 1, col: 0)
        terminal.write("\(chrome)\(T.teeRight)")
        terminal.write(String(repeating: T.horizontal, count: layout.listPanelWidth))
        terminal.write("\(T.teeDown)")
        terminal.write(String(repeating: T.horizontal, count: layout.eventPanelWidth))
        terminal.write("\(T.teeLeft)\(rst)")

        // ── Panel content ──
        let listLines = ListPanel.render(
            state: state,
            startRow: layout.contentStartRow,
            startCol: 1,
            width: layout.listPanelWidth,
            height: layout.contentHeight
        )

        let eventLines = EventPanel.render(
            state: state,
            startRow: layout.contentStartRow,
            startCol: layout.listPanelWidth + 2,
            width: layout.eventPanelWidth,
            height: layout.contentHeight
        )

        let divider = "\(chrome)\(T.vertical)\(rst)"

        for i in 0..<layout.contentHeight {
            terminal.moveTo(row: layout.contentStartRow + i, col: 0)
            let leftLine = i < listLines.count ? listLines[i] : String(repeating: " ", count: layout.listPanelWidth)
            let rightLine = i < eventLines.count ? eventLines[i] : String(repeating: " ", count: layout.eventPanelWidth)
            terminal.write("\(chrome)\(T.vertical)\(rst)")
            terminal.write(leftLine)
            terminal.write(divider)
            terminal.write(rightLine)
            terminal.write("\(chrome)\(T.vertical)\(rst)")
        }

        // ── Modal overlays ──
        switch state.screen {
        case .create, .edit:
            let fields: [FormField] = [.title, .startDate, .endDate, .allDay, .location, .recurrence, .notes]
            let modalLines = ModalOverlay.renderForm(
                state: state,
                title: state.screen == .create ? "New Event" : "Edit Event",
                fields: fields,
                width: layout.totalWidth,
                height: layout.totalHeight
            )
            for line in modalLines {
                terminal.moveTo(row: line.row, col: line.col)
                terminal.write(line.content)
            }

        case .createCalendar:
            let modalLines = ModalOverlay.renderForm(
                state: state, title: "New Calendar", fields: [.title],
                width: layout.totalWidth, height: layout.totalHeight
            )
            for line in modalLines { terminal.moveTo(row: line.row, col: line.col); terminal.write(line.content) }

        case .renameCalendar:
            let modalLines = ModalOverlay.renderForm(
                state: state, title: "Rename Calendar", fields: [.title],
                width: layout.totalWidth, height: layout.totalHeight
            )
            for line in modalLines { terminal.moveTo(row: line.row, col: line.col); terminal.write(line.content) }

        case .confirmDelete:
            let modalLines = ModalOverlay.renderConfirmDelete(state: state, width: layout.totalWidth, height: layout.totalHeight)
            for line in modalLines { terminal.moveTo(row: line.row, col: line.col); terminal.write(line.content) }

        case .confirmDeleteCalendar:
            let modalLines = ModalOverlay.renderConfirmDeleteCalendar(state: state, width: layout.totalWidth, height: layout.totalHeight)
            for line in modalLines { terminal.moveTo(row: line.row, col: line.col); terminal.write(line.content) }

        case .sortMenu:
            let modalLines = ModalOverlay.renderSortMenu(state: state, width: layout.totalWidth, height: layout.totalHeight)
            for line in modalLines { terminal.moveTo(row: line.row, col: line.col); terminal.write(line.content) }

        case .main, .filter:
            break
        }

        // ── Status separator ──
        let statusSepRow = layout.contentStartRow + layout.contentHeight
        terminal.moveTo(row: statusSepRow, col: 0)
        terminal.write("\(chrome)\(T.teeRight)")
        terminal.write(String(repeating: T.horizontal, count: layout.listPanelWidth))
        terminal.write("\(T.teeUp)")
        terminal.write(String(repeating: T.horizontal, count: layout.eventPanelWidth))
        terminal.write("\(T.teeLeft)\(rst)")

        // ── Status line ──
        let sBg = T.statusBg
        terminal.moveTo(row: statusSepRow + 1, col: 0)
        if let msg = state.statusMessage {
            let style = state.statusIsError ? T.fgRed : T.fgGreen
            let content = Theme.padRight(" \(style)\(msg)\(rst)\(sBg)", width: layout.innerWidth)
            terminal.write("\(chrome)\(T.vertical)\(rst)\(sBg)\(content)\(rst)\(chrome)\(T.vertical)\(rst)")
        } else {
            let content = String(repeating: " ", count: layout.innerWidth)
            terminal.write("\(chrome)\(T.vertical)\(rst)\(sBg)\(content)\(rst)\(chrome)\(T.vertical)\(rst)")
        }

        // ── Footer separator ──
        terminal.moveTo(row: statusSepRow + 2, col: 0)
        terminal.write("\(chrome)\(T.teeRight)\(String(repeating: T.horizontal, count: layout.innerWidth))\(T.teeLeft)\(rst)")

        // ── Footer ──
        terminal.moveTo(row: statusSepRow + 3, col: 0)
        let hotkeyContent = HotkeyBar.renderContent(state: state, width: layout.innerWidth)
        terminal.write("\(chrome)\(T.vertical)\(rst)\(T.footerBg)\(Theme.padRight(hotkeyContent, width: layout.innerWidth))\(rst)\(chrome)\(T.vertical)\(rst)")

        // ── Bottom border ──
        terminal.moveTo(row: statusSepRow + 4, col: 0)
        terminal.write("\(chrome)\(T.bottomLeft)\(String(repeating: T.horizontal, count: layout.innerWidth))\(T.bottomRight)\(rst)")

        terminal.flush()
    }
}
