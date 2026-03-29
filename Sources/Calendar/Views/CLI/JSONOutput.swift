import Foundation
import CalendarKit

enum OutputFormat: String {
    case json
    case table

    static func detect(from flag: String?) -> OutputFormat {
        if let flag = flag {
            return OutputFormat(rawValue: flag.lowercased()) ?? .table
        }
        return isatty(STDOUT_FILENO) != 0 ? .table : .json
    }
}

struct JSONEnvelope<T: Encodable>: Encodable {
    let ok: Bool
    let data: T?
    let error: JSONError?
}

struct JSONError: Encodable {
    let code: String
    let message: String
}

struct JSONMessage: Encodable {
    let message: String
}

enum JSONOutput {
    private static var encoder: JSONEncoder {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        e.dateEncodingStrategy = .iso8601
        return e
    }

    static func success<T: Encodable>(_ data: T) {
        let envelope = JSONEnvelope(ok: true, data: data, error: nil)
        printJSON(envelope)
    }

    static func message(_ msg: String) {
        let envelope = JSONEnvelope(ok: true, data: JSONMessage(message: msg), error: nil)
        printJSON(envelope)
    }

    static func error(_ err: CalendarError) {
        let envelope = JSONEnvelope<String>(
            ok: false,
            data: nil,
            error: JSONError(code: err.errorCode, message: err.errorDescription ?? "Unknown error")
        )
        printJSON(envelope)
    }

    private static func printJSON<T: Encodable>(_ value: T) {
        guard let data = try? encoder.encode(value),
              let string = String(data: data, encoding: .utf8) else {
            print("{\"ok\": false, \"error\": {\"code\": \"encoding_error\", \"message\": \"Failed to encode JSON\"}}")
            return
        }
        print(string)
    }
}
