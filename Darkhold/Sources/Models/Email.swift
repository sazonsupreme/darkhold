import Foundation
import SwiftData

/// Represents an email captured via screen reading from Outlook.
@Model
final class Email {
    var id: UUID
    var subject: String
    var sender: String
    var recipients: [String]
    var bodyPreview: String
    var fullBody: String?
    var receivedDate: Date?

    // AI-generated
    var summary: String?
    var actionItems: [String]
    var priority: EmailPriority
    var requiresResponse: Bool

    // Metadata
    var capturedAt: Date
    var isSummarized: Bool
    var isProcessed: Bool
    var screenshotPath: String?

    init(
        subject: String,
        sender: String,
        recipients: [String] = [],
        bodyPreview: String,
        receivedDate: Date? = nil
    ) {
        self.id = UUID()
        self.subject = subject
        self.sender = sender
        self.recipients = recipients
        self.bodyPreview = bodyPreview
        self.receivedDate = receivedDate
        self.actionItems = []
        self.priority = .normal
        self.requiresResponse = false
        self.capturedAt = Date()
        self.isSummarized = false
        self.isProcessed = false
    }
}

enum EmailPriority: String, Codable, CaseIterable {
    case urgent = "urgent"
    case high = "high"
    case normal = "normal"
    case low = "low"
}
