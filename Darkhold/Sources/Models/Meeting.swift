import Foundation
import SwiftData

/// Represents a captured meeting — either from calendar OCR or a recorded/transcribed session.
@Model
final class Meeting {
    var id: UUID
    var title: String
    var startTime: Date
    var endTime: Date?
    var attendees: [String]
    var source: CaptureSource

    // Recording & Transcription
    var audioFilePath: String?
    var transcriptionMarkdownPath: String?
    var transcriptionText: String?

    // AI-generated
    var summary: String?
    var actionItems: [String]

    // Metadata
    var capturedAt: Date
    var isRecorded: Bool
    var isTranscribed: Bool
    var isSummarized: Bool

    init(
        title: String,
        startTime: Date,
        endTime: Date? = nil,
        attendees: [String] = [],
        source: CaptureSource = .calendarOCR
    ) {
        self.id = UUID()
        self.title = title
        self.startTime = startTime
        self.endTime = endTime
        self.attendees = attendees
        self.source = source
        self.actionItems = []
        self.capturedAt = Date()
        self.isRecorded = false
        self.isTranscribed = false
        self.isSummarized = false
    }
}

/// Where the data was captured from.
enum CaptureSource: String, Codable {
    case calendarOCR = "calendar_ocr"
    case emailOCR = "email_ocr"
    case teamsOCR = "teams_ocr"
    case audioRecording = "audio_recording"
    case manual = "manual"
}
