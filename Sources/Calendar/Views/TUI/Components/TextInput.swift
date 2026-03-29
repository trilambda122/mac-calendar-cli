final class TextInput {
    var text: String
    var cursorPosition: Int
    var label: String
    var placeholder: String

    init(label: String, text: String = "", placeholder: String = "") {
        self.label = label
        self.text = text
        self.cursorPosition = text.count
        self.placeholder = placeholder
    }

    func handleKey(_ key: KeyPress) -> Bool {
        switch key {
        case .char(let ch):
            let index = text.index(text.startIndex, offsetBy: cursorPosition)
            text.insert(ch, at: index)
            cursorPosition += 1
            return true

        case .backspace:
            guard cursorPosition > 0 else { return false }
            let index = text.index(text.startIndex, offsetBy: cursorPosition - 1)
            text.remove(at: index)
            cursorPosition -= 1
            return true

        case .delete:
            guard cursorPosition < text.count else { return false }
            let index = text.index(text.startIndex, offsetBy: cursorPosition)
            text.remove(at: index)
            return true

        case .left:
            if cursorPosition > 0 {
                cursorPosition -= 1
                return true
            }
            return false

        case .right:
            if cursorPosition < text.count {
                cursorPosition += 1
                return true
            }
            return false

        case .space:
            let index = text.index(text.startIndex, offsetBy: cursorPosition)
            text.insert(" ", at: index)
            cursorPosition += 1
            return true

        default:
            return false
        }
    }

    func render(width: Int, isFocused: Bool) -> String {
        let labelStr = "\(Theme.bold)\(label):\(Theme.reset) "
        let labelWidth = label.count + 2 // "label: "
        let fieldWidth = width - labelWidth

        let displayText: String
        if text.isEmpty && !isFocused {
            displayText = "\(Theme.dim)\(placeholder)\(Theme.reset)"
        } else {
            // Show text with cursor
            let visibleText = text.count > fieldWidth
                ? String(text.suffix(fieldWidth - 1))
                : text

            if isFocused {
                // Insert cursor character
                let adjustedCursor = min(cursorPosition, visibleText.count)
                let before = String(visibleText.prefix(adjustedCursor))
                let after = String(visibleText.suffix(from: visibleText.index(visibleText.startIndex, offsetBy: adjustedCursor)))
                let cursorChar = after.isEmpty ? " " : String(after.prefix(1))
                let remaining = after.isEmpty ? "" : String(after.dropFirst())
                displayText = "\(before)\(Theme.reverse)\(cursorChar)\(Theme.reset)\(remaining)"
            } else {
                displayText = visibleText
            }
        }

        let fieldBorder = isFocused ? Theme.accent : Theme.dim
        return "\(labelStr)\(fieldBorder)[\(Theme.reset)\(Theme.padRight(displayText, width: fieldWidth - 2))\(fieldBorder)]\(Theme.reset)"
    }
}
