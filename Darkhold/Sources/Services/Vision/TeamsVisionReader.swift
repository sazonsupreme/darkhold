import Foundation
import CoreGraphics

/// Reads chat messages and channel posts from Microsoft Teams via screen capture + OCR.
actor TeamsVisionReader {

    private let screenCapture = ScreenCaptureService()
    private let ocr = OCRService()

    static let teamsAppName = "Microsoft Teams"

    struct ChatEntry: Sendable {
        let sender: String
        let message: String
        let timestamp: String?
        let chatName: String?
    }

    // MARK: - Capture Teams Chat

    /// Capture the Teams window and extract visible chat messages.
    func readCurrentChat() async throws -> [ChatEntry] {
        #if os(macOS)
        let image = try await screenCapture.captureWindow(appName: Self.teamsAppName)
        let textBlocks = try await ocr.recognizeTextInReadingOrder(in: image)
        return parseChatBlocks(textBlocks)
        #else
        throw ScreenCaptureService.CaptureError.platformNotSupported
        #endif
    }

    /// Capture all visible Teams windows and extract messages.
    func readAllVisibleChats() async throws -> [ChatEntry] {
        #if os(macOS)
        let images = try await screenCapture.captureAllWindows(appName: Self.teamsAppName)
        var allEntries: [ChatEntry] = []
        for image in images {
            let textBlocks = try await ocr.recognizeTextInReadingOrder(in: image)
            allEntries.append(contentsOf: parseChatBlocks(textBlocks))
        }
        return allEntries
        #else
        throw ScreenCaptureService.CaptureError.platformNotSupported
        #endif
    }

    // MARK: - Parse Chat Messages

    /// Parse OCR text blocks into chat message entries.
    /// Teams chat layout typically shows:
    ///   - Sender name (bold, left-aligned)
    ///   - Timestamp (right of sender or below)
    ///   - Message body (below sender)
    private func parseChatBlocks(_ blocks: [OCRService.TextBlock]) -> [ChatEntry] {
        var entries: [ChatEntry] = []
        var currentSender: String?
        var currentTimestamp: String?
        var currentMessage: [String] = []
        var chatName: String?

        // Try to detect the chat/channel name from the top of the window
        if let firstBlock = blocks.first {
            let text = firstBlock.text.trimmingCharacters(in: .whitespaces)
            // Chat/channel name is usually at the top, high Y position
            if firstBlock.boundingBox.midY > 0.9 {
                chatName = text
            }
        }

        for block in blocks {
            let text = block.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { continue }

            // Skip UI chrome
            if isTeamsUIElement(text) { continue }

            // Detect sender name pattern: typically a name followed by a timestamp
            // Sender names are usually left-aligned and on their own line
            if looksLikeSenderName(text, boundingBox: block.boundingBox) {
                // Save previous message if any
                if let sender = currentSender, !currentMessage.isEmpty {
                    entries.append(ChatEntry(
                        sender: sender,
                        message: currentMessage.joined(separator: " "),
                        timestamp: currentTimestamp,
                        chatName: chatName
                    ))
                }

                currentSender = text
                currentMessage = []
                currentTimestamp = nil
                continue
            }

            // Detect timestamps
            if isTimestamp(text) {
                currentTimestamp = text
                continue
            }

            // Everything else is message body
            currentMessage.append(text)
        }

        // Don't forget the last message
        if let sender = currentSender, !currentMessage.isEmpty {
            entries.append(ChatEntry(
                sender: sender,
                message: currentMessage.joined(separator: " "),
                timestamp: currentTimestamp,
                chatName: chatName
            ))
        }

        return entries
    }

    // MARK: - Heuristics

    private func looksLikeSenderName(_ text: String, boundingBox: CGRect) -> Bool {
        // Sender names are usually:
        // - Short (1-3 words)
        // - Left-aligned (x near 0)
        // - Don't contain common message patterns
        let words = text.split(separator: " ")
        let isShort = words.count <= 4
        let isLeftAligned = boundingBox.minX < 0.3
        let isNotAMessage = !text.contains("?") && !text.contains("!") && text.count < 40

        return isShort && isLeftAligned && isNotAMessage
    }

    private func isTimestamp(_ text: String) -> Bool {
        let patterns = [
            #/\d{1,2}:\d{2}\s*(AM|PM)/#,
            #/\d{1,2}:\d{2}/#,
        ]
        for pattern in patterns {
            if text.firstMatch(of: pattern) != nil { return true }
        }
        let keywords = ["Yesterday", "Today", "Just now", "minutes ago", "hours ago"]
        return keywords.contains(where: { text.localizedCaseInsensitiveContains($0) })
    }

    private func isTeamsUIElement(_ text: String) -> Bool {
        let uiKeywords = [
            "Chat", "Teams", "Calendar", "Calls", "Files", "Activity",
            "Search", "New chat", "Meet", "Type a new message",
            "Reply", "Send", "Attach", "GIF", "Sticker", "Emoji",
            "More options", "..."
        ]
        return uiKeywords.contains(where: { text == $0 || text.hasPrefix($0) })
    }
}
