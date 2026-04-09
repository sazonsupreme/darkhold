import Foundation
import SwiftData

/// A weekly rollup of all captured meetings, emails, messages, and action items.
@Model
final class WeeklySummary {
    var id: UUID
    var weekStartDate: Date
    var weekEndDate: Date

    // Aggregated counts
    var meetingCount: Int
    var emailCount: Int
    var teamsMessageCount: Int
    var todoItemsCreated: Int
    var todoItemsCompleted: Int
    var todoItemsOutstanding: Int

    // AI-generated content
    var executiveSummary: String?
    var keyDecisions: [String]
    var outstandingActions: [String]
    var upcomingDeadlines: [String]
    var riskItems: [String]

    // Export
    var markdownPath: String?
    var generatedAt: Date?

    init(weekStartDate: Date, weekEndDate: Date) {
        self.id = UUID()
        self.weekStartDate = weekStartDate
        self.weekEndDate = weekEndDate
        self.meetingCount = 0
        self.emailCount = 0
        self.teamsMessageCount = 0
        self.todoItemsCreated = 0
        self.todoItemsCompleted = 0
        self.todoItemsOutstanding = 0
        self.keyDecisions = []
        self.outstandingActions = []
        self.upcomingDeadlines = []
        self.riskItems = []
    }
}
