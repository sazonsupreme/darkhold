import Foundation
import SwiftData

/// Represents a Teams message captured via screen reading.
@Model
final class TeamsMessage {
    var id: UUID
    var sender: String
    var content: String
    var channelOrChat: String
    var timestamp: Date?

    // AI-generated
    var summary: String?
    var actionItems: [String]
    var requiresResponse: Bool
    var suggestedResponse: String?

    // Metadata
    var capturedAt: Date
    var isProcessed: Bool
    var screenshotPath: String?
    var messageType: TeamsMessageType

    init(
        sender: String,
        content: String,
        channelOrChat: String,
        timestamp: Date? = nil,
        messageType: TeamsMessageType = .chat
    ) {
        self.id = UUID()
        self.sender = sender
        self.content = content
        self.channelOrChat = channelOrChat
        self.timestamp = timestamp
        self.actionItems = []
        self.requiresResponse = false
        self.capturedAt = Date()
        self.isProcessed = false
        self.messageType = messageType
    }
}

enum TeamsMessageType: String, Codable {
    case chat = "chat"
    case channel = "channel"
    case notification = "notification"
}
