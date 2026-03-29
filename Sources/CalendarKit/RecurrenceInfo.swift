import Foundation

public enum RecurrenceFrequency: String, Codable, Sendable, CaseIterable {
    case daily
    case weekly
    case monthly
    case yearly

    public var displayLabel: String {
        switch self {
        case .daily: return "Daily"
        case .weekly: return "Weekly"
        case .monthly: return "Monthly"
        case .yearly: return "Yearly"
        }
    }
}

public struct RecurrenceInfo: Codable, Sendable {
    public var frequency: RecurrenceFrequency
    public var interval: Int

    public init(frequency: RecurrenceFrequency, interval: Int = 1) {
        self.frequency = frequency
        self.interval = interval
    }

    public var displayLabel: String {
        if interval == 1 {
            return frequency.displayLabel
        }
        switch frequency {
        case .daily: return "Every \(interval) days"
        case .weekly: return "Every \(interval) weeks"
        case .monthly: return "Every \(interval) months"
        case .yearly: return "Every \(interval) years"
        }
    }
}
