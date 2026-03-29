enum Theme {
    // MARK: - Box Drawing (Rounded)
    static let topLeft = "╭"
    static let topRight = "╮"
    static let bottomLeft = "╰"
    static let bottomRight = "╯"
    static let horizontal = "─"
    static let vertical = "│"
    static let teeRight = "├"
    static let teeLeft = "┤"
    static let teeDown = "┬"
    static let teeUp = "┴"
    static let cross = "┼"

    // MARK: - ANSI Colors
    static let reset = "\u{1b}[0m"
    static let bold = "\u{1b}[1m"
    static let dim = "\u{1b}[2m"
    static let italic = "\u{1b}[3m"
    static let underline = "\u{1b}[4m"
    static let strikethrough = "\u{1b}[9m"
    static let reverse = "\u{1b}[7m"

    // Foreground colors
    static let fgRed = "\u{1b}[31m"
    static let fgGreen = "\u{1b}[32m"
    static let fgYellow = "\u{1b}[33m"
    static let fgBlue = "\u{1b}[34m"
    static let fgMagenta = "\u{1b}[35m"
    static let fgCyan = "\u{1b}[36m"
    static let fgWhite = "\u{1b}[37m"
    static let fgGray = "\u{1b}[90m"

    // Background colors
    static let bgBlue = "\u{1b}[44m"
    static let bgCyan = "\u{1b}[46m"

    // MARK: - Semantic Styles
    static let selected = "\u{1b}[7m"          // Reverse video
    static let priorityHigh = "\u{1b}[1;31m"   // Bold red
    static let priorityMed = "\u{1b}[33m"       // Yellow
    static let priorityLow = "\u{1b}[34m"       // Blue
    static let overdue = "\u{1b}[1;31m"          // Bold red
    static let today = "\u{1b}[1;32m"            // Bold green
    static let completed = "\u{1b}[2;9m"         // Dim + strikethrough
    static let accent = "\u{1b}[36m"             // Cyan
    static let headerBg = "\u{1b}[44;37;1m"     // Blue bg, white fg, bold
    static let footerBg = "\u{1b}[100m"          // Dark gray bg
    static let statusBg = "\u{1b}[48;5;236m"    // Dark gray bg for status bar
    static let brandGray = "\u{1b}[90m"          // Gray for chrome/borders
    static let brandRed = "\u{1b}[31m"           // Red for delete dialogs

    // MARK: - Icons
    static let checkboxEmpty = "[ ]"
    static let checkboxDone = "[x]"
    static let arrowRight = "▸"
    static let bullet = "•"

    // MARK: - Helpers

    static func styled(_ text: String, _ style: String) -> String {
        "\(style)\(text)\(reset)"
    }

    static func horizontalLine(width: Int) -> String {
        String(repeating: horizontal, count: width)
    }

    static func padRight(_ text: String, width: Int) -> String {
        let visibleLength = stripAnsi(text).count
        if visibleLength >= width {
            return text
        }
        return text + String(repeating: " ", count: width - visibleLength)
    }

    static func truncate(_ text: String, maxWidth: Int) -> String {
        guard text.count > maxWidth else { return text }
        if maxWidth <= 1 { return "\u{2026}" }
        return String(text.prefix(maxWidth - 1)) + "\u{2026}"
    }

    static func stripAnsi(_ text: String) -> String {
        text.replacingOccurrences(
            of: "\u{1b}\\[[0-9;]*[a-zA-Z]",
            with: "",
            options: .regularExpression
        )
    }

    /// Sanitize user-provided text to prevent terminal escape injection.
    /// Strips CSI and OSC sequences that could spoof UI or trigger terminal actions.
    static func sanitize(_ text: String) -> String {
        var result = text
        // Strip CSI sequences: ESC[ ... (letter)
        result = result.replacingOccurrences(
            of: "\u{1b}\\[[0-9;]*[A-Za-z]",
            with: "",
            options: .regularExpression
        )
        // Strip OSC sequences: ESC] ... (BEL or ST)
        result = result.replacingOccurrences(
            of: "\u{1b}\\][^\u{07}\u{1b}]*(?:\u{07}|\u{1b}\\\\)",
            with: "",
            options: .regularExpression
        )
        // Strip any remaining raw ESC characters
        result = result.replacingOccurrences(of: "\u{1b}", with: "")
        return result
    }
}
