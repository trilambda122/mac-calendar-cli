import ArgumentParser
import CalendarKit

@main
struct RootCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: AppConfig.appName,
        abstract: AppConfig.description,
        version: AppConfig.version,
        subcommands: [
            ListCommand.self,
            ShowCommand.self,
            TodayCommand.self,
            TomorrowCommand.self,
            AddCommand.self,
            EditCommand.self,
            DeleteCommand.self,
            CreateCalendarCommand.self,
            DeleteCalendarCommand.self,
            ExportCommand.self,
            ImportCommand.self,
            ConfigCommand.self,
        ]
    )

    mutating func run() async throws {
        let controller = AppController()
        try await controller.run()
    }
}
