import Foundation
import CalendarKit

enum DateRangeBar {
    static func render(state: AppState, width: Int) -> String {
        let rangeLabel = DateTimeFormatters.formatDateRange(state.dateRangeStart, state.dateRangeEnd)
        let viewLabel = "[\(state.viewMode.label)]"
        let content = "< \(rangeLabel) >  \(Theme.dim)\(viewLabel)\(Theme.reset)"
        return Theme.padRight(" \(content)", width: width)
    }
}
