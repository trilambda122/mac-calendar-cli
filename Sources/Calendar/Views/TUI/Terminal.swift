import Darwin
import Foundation

enum KeyPress: Equatable {
    case char(Character)
    case enter
    case escape
    case tab
    case backspace
    case delete
    case up
    case down
    case left
    case right
    case ctrlC
    case ctrlD
    case space
    case unknown
}

final class Terminal {
    private var originalTermios = termios()
    private var isRawMode = false

    deinit {
        if isRawMode {
            disableRawMode()
        }
    }

    // MARK: - Raw Mode

    func enableRawMode() {
        tcgetattr(STDIN_FILENO, &originalTermios)
        var raw = originalTermios
        // Disable echo, canonical mode, signals, and input processing
        raw.c_lflag &= ~UInt(ECHO | ICANON | ISIG | IEXTEN)
        raw.c_iflag &= ~UInt(IXON | ICRNL | BRKINT | INPCK | ISTRIP)
        raw.c_oflag &= ~UInt(OPOST)
        raw.c_cflag |= UInt(CS8)
        // Minimum 0 bytes, timeout 100ms
        raw.c_cc.16 = 0  // VMIN
        raw.c_cc.17 = 1  // VTIME (1 = 100ms)
        tcsetattr(STDIN_FILENO, TCSAFLUSH, &raw)
        isRawMode = true
    }

    func disableRawMode() {
        if isRawMode {
            tcsetattr(STDIN_FILENO, TCSAFLUSH, &originalTermios)
            isRawMode = false
        }
    }

    // MARK: - Screen Control

    func enterAlternateScreen() {
        write("\u{1b}[?1049h")
        hideCursor()
        clearScreen()
    }

    func leaveAlternateScreen() {
        showCursor()
        write("\u{1b}[?1049l")
    }

    func clearScreen() {
        write("\u{1b}[2J")
        moveTo(row: 0, col: 0)
    }

    func moveTo(row: Int, col: Int) {
        write("\u{1b}[\(row + 1);\(col + 1)H")
    }

    func clearLine() {
        write("\u{1b}[2K")
    }

    func hideCursor() {
        write("\u{1b}[?25l")
    }

    func showCursor() {
        write("\u{1b}[?25h")
    }

    // MARK: - Size

    func getSize() -> (width: Int, height: Int) {
        var ws = winsize()
        if ioctl(STDOUT_FILENO, TIOCGWINSZ, &ws) == -1 {
            return (80, 24)
        }
        return (Int(ws.ws_col), Int(ws.ws_row))
    }

    // MARK: - Output

    func write(_ string: String) {
        let data = Array(string.utf8)
        data.withUnsafeBufferPointer { buffer in
            _ = Darwin.write(STDOUT_FILENO, buffer.baseAddress, buffer.count)
        }
    }

    func flush() {
        fflush(stdout)
    }

    // MARK: - Input

    func readKey() -> KeyPress? {
        var buf = [UInt8](repeating: 0, count: 4)
        let bytesRead = read(STDIN_FILENO, &buf, 4)

        guard bytesRead > 0 else { return nil }

        // Single byte
        if bytesRead == 1 {
            switch buf[0] {
            case 3: return .ctrlC
            case 4: return .ctrlD
            case 9: return .tab
            case 13: return .enter
            case 27: return .escape
            case 32: return .space
            case 127: return .backspace
            default:
                if buf[0] >= 32 && buf[0] < 127 {
                    return .char(Character(UnicodeScalar(buf[0])))
                }
                return .unknown
            }
        }

        // Escape sequences
        if bytesRead >= 3 && buf[0] == 27 && buf[1] == 91 {
            switch buf[2] {
            case 65: return .up     // ESC[A
            case 66: return .down   // ESC[B
            case 67: return .right  // ESC[C
            case 68: return .left   // ESC[D
            case 51:
                if bytesRead >= 4 && buf[3] == 126 { return .delete } // ESC[3~
                return .unknown
            default: return .unknown
            }
        }

        // Multi-byte UTF-8 character
        if let str = String(bytes: buf.prefix(bytesRead), encoding: .utf8),
           let char = str.first {
            return .char(char)
        }

        return .unknown
    }
}
