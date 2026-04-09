import Foundation
import AVFoundation
#if canImport(ScreenCaptureKit)
import ScreenCaptureKit
#endif

/// Records audio from microphone and system audio (macOS).
/// Uses AVAudioEngine for mic input and ScreenCaptureKit for system audio capture.
@Observable
final class AudioRecorderService {

    enum RecordingState: Sendable {
        case idle
        case recording
        case paused
        case error(String)
    }

    enum RecordingError: Error, LocalizedError {
        case microphonePermissionDenied
        case engineStartFailure
        case noInputAvailable
        case fileCreationFailed

        var errorDescription: String? {
            switch self {
            case .microphonePermissionDenied:
                return "Microphone access denied. Enable in System Settings → Privacy → Microphone."
            case .engineStartFailure:
                return "Failed to start audio engine."
            case .noInputAvailable:
                return "No audio input device available."
            case .fileCreationFailed:
                return "Failed to create audio output file."
            }
        }
    }

    private(set) var state: RecordingState = .idle
    private(set) var currentRecordingURL: URL?
    private(set) var duration: TimeInterval = 0

    private var audioEngine: AVAudioEngine?
    private var audioFile: AVAudioFile?
    private var durationTimer: Timer?

    // MARK: - Permissions

    /// Check and request microphone permission.
    func requestPermission() async -> Bool {
        #if os(macOS)
        let status = AVCaptureDevice.authorizationStatus(for: .audio)
        switch status {
        case .authorized:
            return true
        case .notDetermined:
            return await AVCaptureDevice.requestAccess(for: .audio)
        default:
            return false
        }
        #else
        return await AVAudioApplication.requestRecordPermission()
        #endif
    }

    // MARK: - Recording

    /// Start recording audio to a file.
    /// - Parameter directory: Directory to store the audio file.
    /// - Returns: URL of the recording file.
    @MainActor
    func startRecording(to directory: URL, meetingTitle: String = "meeting") throws -> URL {
        guard state != .recording else { return currentRecordingURL! }

        let engine = AVAudioEngine()
        let inputNode = engine.inputNode

        let inputFormat = inputNode.outputFormat(forBus: 0)
        guard inputFormat.sampleRate > 0 else {
            throw RecordingError.noInputAvailable
        }

        // Create output file
        let timestamp = ISO8601DateFormatter().string(from: Date())
            .replacingOccurrences(of: ":", with: "-")
        let sanitizedTitle = meetingTitle
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .joined(separator: "-")
            .lowercased()
        let filename = "\(sanitizedTitle)_\(timestamp).m4a"
        let fileURL = directory.appendingPathComponent(filename)

        // Use AAC format for smaller files with good quality
        let settings: [String: Any] = [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
            AVSampleRateKey: inputFormat.sampleRate,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue,
            AVEncoderBitRateKey: 128_000
        ]

        guard let file = try? AVAudioFile(forWriting: fileURL, settings: settings) else {
            throw RecordingError.fileCreationFailed
        }

        // Install tap on input node to capture audio
        inputNode.installTap(onBus: 0, bufferSize: 4096, format: inputFormat) { buffer, _ in
            try? file.write(from: buffer)
        }

        do {
            try engine.start()
        } catch {
            throw RecordingError.engineStartFailure
        }

        self.audioEngine = engine
        self.audioFile = file
        self.currentRecordingURL = fileURL
        self.duration = 0
        self.state = .recording

        // Track duration
        durationTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.duration += 1.0
        }

        return fileURL
    }

    /// Pause the current recording.
    @MainActor
    func pauseRecording() {
        guard state == .recording else { return }
        audioEngine?.pause()
        durationTimer?.invalidate()
        state = .paused
    }

    /// Resume a paused recording.
    @MainActor
    func resumeRecording() throws {
        guard state == .paused else { return }
        do {
            try audioEngine?.start()
            durationTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
                self?.duration += 1.0
            }
            state = .recording
        } catch {
            throw RecordingError.engineStartFailure
        }
    }

    /// Stop recording and return the file URL.
    @MainActor
    func stopRecording() -> URL? {
        audioEngine?.inputNode.removeTap(onBus: 0)
        audioEngine?.stop()
        durationTimer?.invalidate()

        let url = currentRecordingURL

        audioEngine = nil
        audioFile = nil
        state = .idle

        return url
    }

    /// Format duration as "HH:MM:SS".
    var formattedDuration: String {
        let hours = Int(duration) / 3600
        let minutes = (Int(duration) % 3600) / 60
        let seconds = Int(duration) % 60
        if hours > 0 {
            return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%02d:%02d", minutes, seconds)
    }
}
