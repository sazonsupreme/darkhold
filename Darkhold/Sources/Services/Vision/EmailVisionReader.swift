import Foundation
import CoreGraphics

/// Reads email information from Outlook by capturing and OCR-ing the mail window.
/// Parses inbox list view and individual email views.
actor EmailVisionReader {

    private let screenCapture = ScreenCaptureService()
    private let ocr = OCRService()

    static let outlookAppName = "Microsoft Outlook"

    struct EmailEntry: Sendable {
        let subject: String
        let sender: String
        let preview: String
        let timestamp: String?
        let isUnread: Bool
    }

    // MARK: - Capture Inbox

    /// Capture the Outlook Mail window and extract email entries from the inbox list.
    func readInbox() async throws -> [EmailEntry] {
        #if os(macOS)
        let image = try await screenCapture.captureWindow(appName: Self.outlookAppName)
        let textBlocks = try await ocr.recognizeTextInReadingOrder(in: image)
        return parseInboxBlocks(textBlocks)
        #else
        throw ScreenCaptureService.CaptureError.platformNotSupported
        #endif
    }

    /// Capture and read the currently open email body.
    func readOpenEmail() async throws -> String {
        #if os(macOS)
        let image = try await screenCapture.captureWindow(appName: Self.outlookAppName)
        return try await ocr.recognizeText(in: image)
        #else
        throw ScreenCaptureService.CaptureError.platformNotSupported
        #endif
    }

    // MARK: - Parse Inbox

    /// Parse OCR text blocks into structured email entries.
    /// Outlook inbox list typically shows rows with:
    ///   - Sender name (bold/prominent)
    ///   - Subject line
    ///   - Preview text (lighter/smaller)
    ///   - Timestamp (right-aligned)
    private func parseInboxBlocks(_ blocks: [OCRService.TextBlock]) -> [EmailEntry] {
        var entries: [EmailEntry] = []
        var currentSender: String?
        var currentSubject: String?
        var currentPreview: String?
        var currentTimestamp: String?

        // Group blocks by vertical position (approximate rows)
        let rows = groupBlocksByRow(blocks)

        for row in rows {
            let texts = row.map(\.text)
            let combined = texts.joined(separator: " ")

            // Skip navigation/UI elements
            if isUIElement(combined) { continue }

            // Detect timestamp patterns on the right side
            let timestampBlock = row.last.flatMap { block -> String? in
                let text = block.text.trimmingCharacters(in: .whitespaces)
                if isTimestamp(text) { return text }
                return nil
            }

            // Heuristic: in inbox list, first prominent text in a row group is sender,
            // next line is subject, and third is preview
            if currentSender == nil {
                currentSender = texts.first
                currentTimestamp = timestampBlock
            } else if currentSubject == nil {
                currentSubject = combined
            } else {
                currentPreview = combined

                // Emit entry
                entries.append(EmailEntry(
                    subject: currentSubject ?? "No Subject",
                    sender: currentSender ?? "Unknown",
                    preview: currentPreview ?? "",
                    timestamp: currentTimestamp,
                    isUnread: false  // Could detect bold/unread indicator with image analysis
                ))

                currentSender = nil
                currentSubject = nil
                currentPreview = nil
                currentTimestamp = nil
            }
        }

        // Handle any remaining partial entry
        if let sender = currentSender {
            entries.append(EmailEntry(
                subject: currentSubject ?? "No Subject",
                sender: sender,
                preview: currentPreview ?? "",
                timestamp: currentTimestamp,
                isUnread: false
            ))
        }

        return entries
    }

    // MARK: - Helpers

    /// Group text blocks into rows based on vertical proximity.
    private func groupBlocksByRow(_ blocks: [OCRService.TextBlock]) -> [[OCRService.TextBlock]] {
        guard !blocks.isEmpty else { return [] }

        var rows: [[OCRService.TextBlock]] = []
        var currentRow: [OCRService.TextBlock] = [blocks[0]]
        var currentY = blocks[0].boundingBox.midY

        for block in blocks.dropFirst() {
            let blockY = block.boundingBox.midY
            if abs(blockY - currentY) < 0.015 {  // Same row threshold
                currentRow.append(block)
            } else {
                rows.append(currentRow.sorted { $0.boundingBox.minX < $1.boundingBox.minX })
                currentRow = [block]
                currentY = blockY
            }
        }
        if !currentRow.isEmpty {
            rows.append(currentRow.sorted { $0.boundingBox.minX < $1.boundingBox.minX })
        }

        return rows
    }

    private func isTimestamp(_ text: String) -> Bool {
        // Matches patterns like "10:30 AM", "Yesterday", "Mon 3/5", "3/5/2024"
        let patterns = [
            #/\d{1,2}:\d{2}\s*(AM|PM)/#,
            #/\d{1,2}/\d{1,2}/#,
        ]
        for pattern in patterns {
            if text.firstMatch(of: pattern) != nil { return true }
        }
        let keywords = ["Yesterday", "Today", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
        return keywords.contains(where: { text.hasPrefix($0) })
    }

    private func isUIElement(_ text: String) -> Bool {
        let uiKeywords = ["Inbox", "Focused", "Other", "Filter", "Search", "New mail",
                          "All accounts", "Favorites", "Folders"]
        return uiKeywords.contains(where: { text.hasPrefix($0) })
    }
}
