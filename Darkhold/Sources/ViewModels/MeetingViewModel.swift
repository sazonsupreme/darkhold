import SwiftUI
import SwiftData

/// Manages meeting recording, transcription, and summarization workflows.
@MainActor
@Observable
final class MeetingViewModel {

    var recordingState: AudioRecorderService.RecordingState = .idle
    var currentMeetingTitle = ""
    var recordingDuration: String { audioRecorder.formattedDuration }

    private let audioRecorder = AudioRecorderService()
    private let transcriptionService = TranscriptionService()
    private let summarizer = SummarizationService()

    // MARK: - Recording

    func startRecording() async {
        guard await audioRecorder.requestPermission() else {
            recordingState = .error("Microphone permission denied.")
            return
        }

        do {
            try MarkdownExporter.ensureDirectoriesExist()
            let title = currentMeetingTitle.isEmpty ? "Untitled Meeting" : currentMeetingTitle
            _ = try audioRecorder.startRecording(
                to: MarkdownExporter.audioDirectory,
                meetingTitle: title
            )
            recordingState = .recording
        } catch {
            recordingState = .error(error.localizedDescription)
        }
    }

    func pauseRecording() {
        audioRecorder.pauseRecording()
        recordingState = .paused
    }

    func resumeRecording() {
        try? audioRecorder.resumeRecording()
        recordingState = .recording
    }

    func stopRecording() async {
        guard let audioURL = audioRecorder.stopRecording() else {
            recordingState = .idle
            return
        }

        recordingState = .idle
        let title = currentMeetingTitle.isEmpty ? "Untitled Meeting" : currentMeetingTitle

        // Transcribe in background
        Task.detached { [title] in
            do {
                let transcription = TranscriptionService()
                try await transcription.loadModel(size: .base)
                let result = try await transcription.transcribe(audioFileURL: audioURL)

                // Export transcript as markdown
                _ = try MarkdownExporter.exportMeeting(
                    title: title,
                    date: Date(),
                    transcript: result.text,
                    summary: nil,
                    actionItems: []
                )

                // Summarize
                let summarizer = SummarizationService()
                let summaryResult = try await summarizer.summarizeMeeting(
                    title: title,
                    transcript: result.text
                )

                // Re-export with summary
                _ = try MarkdownExporter.exportMeeting(
                    title: title,
                    date: Date(),
                    transcript: result.text,
                    summary: summaryResult.summary,
                    actionItems: summaryResult.actionItems
                )

                // TODO: Store Meeting model in SwiftData
                // TODO: Create TodoItems from extracted action items

            } catch {
                print("[MeetingViewModel] Post-recording processing failed: \(error)")
            }
        }

        currentMeetingTitle = ""
    }

    func dismissError() {
        recordingState = .idle
    }
}
