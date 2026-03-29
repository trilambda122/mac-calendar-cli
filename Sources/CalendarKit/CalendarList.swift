import Foundation

public struct CalendarList: Identifiable, Codable, Sendable {
    public let id: String
    public var title: String
    public var color: String
    public var eventCount: Int

    public init(
        id: String,
        title: String,
        color: String = "#007AFF",
        eventCount: Int = 0
    ) {
        self.id = id
        self.title = title
        self.color = color
        self.eventCount = eventCount
    }
}
