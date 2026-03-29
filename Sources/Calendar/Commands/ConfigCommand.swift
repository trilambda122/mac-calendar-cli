import ArgumentParser
import Foundation
import CalendarKit

struct ConfigCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "config",
        abstract: "View or update configuration",
        subcommands: [
            ConfigShowCommand.self,
            ConfigSetCommand.self,
            ConfigResetCommand.self,
            ConfigPathCommand.self,
        ],
        defaultSubcommand: ConfigShowCommand.self
    )
}

struct ConfigShowCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "show", abstract: "Show current configuration")

    @Option(name: .long, help: "Output format (json or table)")
    var format: String?

    mutating func run() async throws {
        let outputFormat = OutputFormat.detect(from: format)
        let config = UserConfig.load()

        switch outputFormat {
        case .json: JSONOutput.success(config)
        case .table: TableOutput.printConfig(config)
        }
    }
}

struct ConfigSetCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "set", abstract: "Set a configuration value")

    @Option(name: .long, help: "Default calendar name")
    var defaultCalendar: String?

    @Option(name: .long, help: "Default view (day or week)")
    var defaultView: String?

    @Option(name: .long, help: "Default range in days")
    var defaultRangeDays: Int?

    @Option(name: .long, help: "Default sort field (startDate, title)")
    var defaultSort: String?

    @Option(name: .long, help: "Sort direction (ascending, descending)")
    var sortDirection: String?

    @Option(name: .long, help: "Default output format (auto, json, table)")
    var defaultFormat: String?

    @Option(name: .long, help: "Confirm before deleting (true/false)")
    var confirmDelete: String?

    mutating func run() async throws {
        var config = UserConfig.load()

        if let v = defaultCalendar { config.defaultCalendar = v.isEmpty || v == "none" ? nil : v }
        if let v = defaultView { config.defaultView = v }
        if let v = defaultRangeDays { config.defaultRangeDays = v }
        if let v = defaultSort { config.defaultSort = v }
        if let v = sortDirection { config.sortDirection = v }
        if let v = defaultFormat { config.defaultFormat = v }
        if let v = confirmDelete { config.confirmDelete = v.lowercased() == "true" }

        do {
            try config.save()
            print("Configuration updated.")
        } catch {
            FileHandle.standardError.write(Data("Error saving config: \(error.localizedDescription)\n".utf8))
            throw ExitCode.failure
        }
    }
}

struct ConfigResetCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "reset", abstract: "Reset configuration to defaults")

    mutating func run() async throws {
        do {
            try UserConfig.default.save()
            print("Configuration reset to defaults.")
        } catch {
            FileHandle.standardError.write(Data("Error: \(error.localizedDescription)\n".utf8))
            throw ExitCode.failure
        }
    }
}

struct ConfigPathCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "path", abstract: "Show config file path")

    mutating func run() async throws {
        print(UserConfig.configFile.path)
    }
}
