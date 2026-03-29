import Foundation
import CalendarKit

struct UserConfig: Codable {
    var defaultCalendar: String?
    var defaultView: String
    var defaultRangeDays: Int
    var defaultSort: String
    var sortDirection: String
    var defaultFormat: String
    var confirmDelete: Bool

    static let `default` = UserConfig(
        defaultCalendar: nil,
        defaultView: "week",
        defaultRangeDays: 7,
        defaultSort: "startDate",
        sortDirection: "ascending",
        defaultFormat: "auto",
        confirmDelete: true
    )

    static var configDirectory: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".config")
            .appendingPathComponent("calendar")
    }

    static var configFile: URL {
        configDirectory.appendingPathComponent("config.json")
    }

    static func load() -> UserConfig {
        guard FileManager.default.fileExists(atPath: configFile.path) else {
            return .default
        }
        do {
            let data = try Data(contentsOf: configFile)
            return try JSONDecoder().decode(UserConfig.self, from: data)
        } catch {
            return .default
        }
    }

    func save() throws {
        let dir = UserConfig.configDirectory
        if !FileManager.default.fileExists(atPath: dir.path) {
            try FileManager.default.createDirectory(
                at: dir, withIntermediateDirectories: true,
                attributes: [.posixPermissions: 0o700]
            )
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(self)
        try data.write(to: UserConfig.configFile, options: .atomic)
        try FileManager.default.setAttributes(
            [.posixPermissions: 0o600],
            ofItemAtPath: UserConfig.configFile.path
        )
    }
}
