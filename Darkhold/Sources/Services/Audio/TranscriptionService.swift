import Foundation
#if canImport(WhisperKit)
import WhisperKit
#endif

/// On-device speech-to-text using WhisperKit (open-source Whisper for Apple Silicon).
/// Runs entirely locally using the Apple Neural Engine — no data leaves the device.
actor TranscriptionService {

    enum TranscriptionError: Error, LocalizedError {
        case modelNotLoaded
        case fileNotFound(URL)
        case transcriptionFailed(String)

        var errorDescription: String? {
            switch self {
            case .modelNotLoaded:
                return "Whisper model not loaded. Call loadModel() first."
            case .fileNotFound(let url):
                return "Audio file not found: \(url.path)"
            case .transcriptionFailed(let reason):
                return "Transcription failed: \(reason)"
            }
        }
    }

    struct TranscriptionResult: Sendable {
        let text: String
        let segments: [Segment]
        let language: String
        let duration: TimeInterval

        struct Segment: Sendable {
            let text: String
            let start: TimeInterval
            let end: TimeInterval
        }
    }

    enum ModelSize: String, CaseIterable, Sendable {
        case tiny = "openai_whisper-tiny"
        case base = "openai_whisper-base"
        case small = "openai_whisper-small"
        case medium = "openai_whisper-medium"
        case large = "openai_whisper-large-v3"

        var displayName: String {
            switch self {
            case .tiny: return "Tiny (~75MB, fastest)"
            case .base: return "Base (~150MB, fast)"
            case .small: return "Small (~500MB, balanced)"
            case .medium: return "Medium (~1.5GB, accurate)"
            case .large: return "Large (~3GB, most accurate)"
            }
        }
    }

    private(set) var isModelLoaded = false
    private(set) var currentModelSize: ModelSize?

    #if canImport(WhisperKit)
    private var whisperKit: WhisperKit?
    #endif

    // MARK: - Model Management

    /// Load a Whisper model. Downloads on first use, then cached locally.
    func loadModel(size: ModelSize = .base) async throws {
        #if canImport(WhisperKit)
        whisperKit = try await WhisperKit(model: size.rawValue)
        isModelLoaded = true
        currentModelSize = size
        #else
        // Fallback: log that WhisperKit is not available
        print("[TranscriptionService] WhisperKit not available. Add WhisperKit package dependency.")
        throw TranscriptionError.modelNotLoaded
        #endif
    }

    // MARK: - Transcription

    /// Transcribe an audio file to text.
    func transcribe(audioFileURL: URL) async throws -> TranscriptionResult {
        guard FileManager.default.fileExists(atPath: audioFileURL.path) else {
            throw TranscriptionError.fileNotFound(audioFileURL)
        }

        #if canImport(WhisperKit)
        guard let whisper = whisperKit else {
            throw TranscriptionError.modelNotLoaded
        }

        let results = try await whisper.transcribe(audioPath: audioFileURL.path)

        guard let result = results.first else {
            throw TranscriptionError.transcriptionFailed("No transcription segments returned.")
        }

        let segments = result.segments.map { segment in
            TranscriptionResult.Segment(
                text: segment.text,
                start: TimeInterval(segment.start),
                end: TimeInterval(segment.end)
            )
        }

        return TranscriptionResult(
            text: result.text,
            segments: segments,
            language: result.language ?? "en",
            duration: TimeInterval(result.segments.last?.end ?? 0)
        )
        #else
        throw TranscriptionError.modelNotLoaded
        #endif
    }

    /// Transcribe and format as markdown with timestamps.
    func transcribeToMarkdown(audioFileURL: URL, meetingTitle: String) async throws -> String {
        let result = try await transcribe(audioFileURL: audioFileURL)

        var md = """
        # \(meetingTitle)

        **Date:** \(DateFormatter.localizedString(from: Date(), dateStyle: .long, timeStyle: .short))
        **Duration:** \(formatDuration(result.duration))
        **Language:** \(result.language)

        ---

        ## Transcript


        """

        for segment in result.segments {
            let timestamp = formatTimestamp(segment.start)
            md += "**[\(timestamp)]** \(segment.text.trimmingCharacters(in: .whitespaces))\n\n"
        }

        md += """

        ---

        ## Full Text

        \(result.text)
        """

        return md
    }

    // MARK: - Helpers

    private func formatTimestamp(_ seconds: TimeInterval) -> String {
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%02d:%02d", mins, secs)
    }

    private func formatDuration(_ seconds: TimeInterval) -> String {
        let hours = Int(seconds) / 3600
        let mins = (Int(seconds) % 3600) / 60
        let secs = Int(seconds) % 60
        if hours > 0 {
            return String(format: "%dh %dm %ds", hours, mins, secs)
        }
        return String(format: "%dm %ds", mins, secs)
    }
}
