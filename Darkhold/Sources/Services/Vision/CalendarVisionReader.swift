import Foundation
import CoreGraphics

/// Reads meeting information from Outlook Calendar by capturing and OCR-ing the window.
/// Parses the structured calendar layout to extract meeting titles, times, and attendees.
actor CalendarVisionReader {

    private let screenCapture = ScreenCaptureService()
    private let ocr = OCRService()

    static let outlookAppName = "Microsoft Outlook"

    struct CalendarEntry: Sendable {
        let title: String
        let timeRange: String        // Raw text like "10:00 AM - 11:00 AM"
        let startTime: Date?
        let endTime: Date?
        let attendees: [String]
        let location: String?
    }

    // MARK: - Capture Calendar

    /// Capture the Outlook Calendar window and extract meeting entries.
    func readCalendar() async throws -> [CalendarEntry] {
        #if os(macOS)
        let image = try await screenCapture.captureWindow(appName: Self.outlookAppName)
        let textBlocks = try await ocr.recognizeTextInReadingOrder(in: image)
        return parseCalendarBlocks(textBlocks)
        #else
        // iPadOS: Requires user to take a screenshot or use screen recording
        throw ScreenCaptureService.CaptureError.platformNotSupported
        #endif
    }

    /// Parse raw OCR text blocks into structured calendar entries.
    /// Outlook Calendar day view typically shows:
    ///   - Time slots on the left
    ///   - Meeting blocks with title, attendees, location
    private func parseCalendarBlocks(_ blocks: [OCRService.TextBlock]) -> [CalendarEntry] {
        var entries: [CalendarEntry] = []
        var currentTitle: String?
        var currentTime: String?
        var currentAttendees: [String] = []
        var currentLocation: String?

        let timePattern = #/\d{1,2}:\d{2}\s*(AM|PM)(\s*[-–]\s*\d{1,2}:\d{2}\s*(AM|PM))?/#

        for block in blocks {
            let text = block.text.trimmingCharacters(in: .whitespacesAndNewlines)

            // Detect time ranges: "10:00 AM - 11:00 AM" or "2:30 PM"
            if text.firstMatch(of: timePattern) != nil {
                // Save previous entry if we had one
                if let title = currentTitle {
                    entries.append(CalendarEntry(
                        title: title,
                        timeRange: currentTime ?? "",
                        startTime: parseTime(currentTime),
                        endTime: parseEndTime(currentTime),
                        attendees: currentAttendees,
                        location: currentLocation
                    ))
                }
                currentTime = text
                currentTitle = nil
                currentAttendees = []
                currentLocation = nil
                continue
            }

            // Detect location indicators
            if text.hasPrefix("Location:") || text.hasPrefix("Room:") || text.contains("Conference") {
                currentLocation = text
                    .replacingOccurrences(of: "Location:", with: "")
                    .replacingOccurrences(of: "Room:", with: "")
                    .trimmingCharacters(in: .whitespaces)
                continue
            }

            // Detect attendee lists (usually comma-separated names or email-like patterns)
            if text.contains("@") || text.contains(";") {
                currentAttendees = text
                    .components(separatedBy: CharacterSet(charactersIn: ";,"))
                    .map { $0.trimmingCharacters(in: .whitespaces) }
                    .filter { !$0.isEmpty }
                continue
            }

            // Remaining text is likely a meeting title
            if currentTitle == nil && !text.isEmpty {
                currentTitle = text
            }
        }

        // Don't forget the last entry
        if let title = currentTitle {
            entries.append(CalendarEntry(
                title: title,
                timeRange: currentTime ?? "",
                startTime: parseTime(currentTime),
                endTime: parseEndTime(currentTime),
                attendees: currentAttendees,
                location: currentLocation
            ))
        }

        return entries
    }

    // MARK: - Time Parsing

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "h:mm a"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()

    private func parseTime(_ raw: String?) -> Date? {
        guard let raw else { return nil }
        // Extract first time from "10:00 AM - 11:00 AM" or "10:00 AM"
        let parts = raw.components(separatedBy: CharacterSet(charactersIn: "-–"))
        guard let first = parts.first?.trimmingCharacters(in: .whitespaces) else { return nil }
        return Self.timeFormatter.date(from: first)
    }

    private func parseEndTime(_ raw: String?) -> Date? {
        guard let raw else { return nil }
        let parts = raw.components(separatedBy: CharacterSet(charactersIn: "-–"))
        guard parts.count >= 2 else { return nil }
        return Self.timeFormatter.date(from: parts[1].trimmingCharacters(in: .whitespaces))
    }
}
