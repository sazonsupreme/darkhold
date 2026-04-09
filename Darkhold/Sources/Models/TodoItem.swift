import Foundation
import SwiftData

/// An action item extracted from meetings, emails, or Teams messages.
@Model
final class TodoItem {
    var id: UUID
    var title: String
    var details: String?
    var status: TodoStatus
    var priority: TodoPriority
    var dueDate: Date?
    var assignee: String?

    // Source tracking — where this to-do came from
    var source: CaptureSource
    var sourceMeetingId: UUID?
    var sourceEmailId: UUID?
    var sourceTeamsMessageId: UUID?

    // Metadata
    var createdAt: Date
    var completedAt: Date?
    var isAutoExtracted: Bool

    init(
        title: String,
        details: String? = nil,
        source: CaptureSource,
        priority: TodoPriority = .medium,
        dueDate: Date? = nil,
        assignee: String? = nil,
        isAutoExtracted: Bool = true
    ) {
        self.id = UUID()
        self.title = title
        self.details = details
        self.status = .pending
        self.priority = priority
        self.dueDate = dueDate
        self.assignee = assignee
        self.source = source
        self.createdAt = Date()
        self.isAutoExtracted = isAutoExtracted
    }
}

enum TodoStatus: String, Codable, CaseIterable {
    case pending = "pending"
    case inProgress = "in_progress"
    case completed = "completed"
    case verified = "verified"
    case cancelled = "cancelled"
}

enum TodoPriority: Int, Codable, CaseIterable, Comparable {
    case low = 0
    case medium = 1
    case high = 2
    case urgent = 3

    static func < (lhs: TodoPriority, rhs: TodoPriority) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    var label: String {
        switch self {
        case .low: return "Low"
        case .medium: return "Medium"
        case .high: return "High"
        case .urgent: return "Urgent"
        }
    }
}
