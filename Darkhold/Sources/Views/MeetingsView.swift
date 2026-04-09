import SwiftUI
import SwiftData

/// Displays captured meetings with recording controls and transcription status.
struct MeetingsView: View {

    @Environment(MeetingViewModel.self) private var viewModel
    @Query(sort: \Meeting.startTime, order: .reverse) private var meetings: [Meeting]

    var body: some View {
        VStack(spacing: 0) {
            // Recording controls bar
            recordingBar

            // Meeting list
            List {
                if meetings.isEmpty {
                    ContentUnavailableView(
                        "No Meetings Yet",
                        systemImage: "mic.slash",
                        description: Text("Meetings will appear here when captured from your calendar or recorded.")
                    )
                } else {
                    ForEach(meetings) { meeting in
                        MeetingRow(meeting: meeting)
                    }
                }
            }
        }
        .navigationTitle("Meetings")
    }

    private var recordingBar: some View {
        HStack {
            switch viewModel.recordingState {
            case .idle:
                TextField("Meeting title", text: Binding(
                    get: { viewModel.currentMeetingTitle },
                    set: { viewModel.currentMeetingTitle = $0 }
                ))
                .textFieldStyle(.roundedBorder)

                Button("Start Recording") {
                    Task { await viewModel.startRecording() }
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)

            case .recording:
                HStack(spacing: 8) {
                    Circle()
                        .fill(.red)
                        .frame(width: 10, height: 10)
                    Text("Recording: \(viewModel.currentMeetingTitle)")
                        .fontWeight(.medium)
                    Text(viewModel.recordingDuration)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Pause") { viewModel.pauseRecording() }
                    .buttonStyle(.bordered)
                Button("Stop") {
                    Task { await viewModel.stopRecording() }
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)

            case .paused:
                HStack(spacing: 8) {
                    Circle()
                        .fill(.yellow)
                        .frame(width: 10, height: 10)
                    Text("Paused: \(viewModel.currentMeetingTitle)")
                }
                Spacer()
                Button("Resume") { viewModel.resumeRecording() }
                    .buttonStyle(.bordered)
                Button("Stop") {
                    Task { await viewModel.stopRecording() }
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)

            case .error(let message):
                Label(message, systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.red)
                Spacer()
                Button("Dismiss") { viewModel.dismissError() }
            }
        }
        .padding()
        .background(.bar)
    }
}

struct MeetingRow: View {
    let meeting: Meeting

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(meeting.title)
                    .font(.headline)
                Spacer()
                statusBadges
            }
            HStack {
                Text(meeting.startTime, style: .date)
                Text(meeting.startTime, style: .time)
                if let endTime = meeting.endTime {
                    Text("–")
                    Text(endTime, style: .time)
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)

            if let summary = meeting.summary {
                Text(summary)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            if !meeting.actionItems.isEmpty {
                Text("\(meeting.actionItems.count) action items")
                    .font(.caption)
                    .foregroundStyle(.purple)
            }
        }
        .padding(.vertical, 4)
    }

    private var statusBadges: some View {
        HStack(spacing: 4) {
            if meeting.isRecorded {
                Image(systemName: "waveform")
                    .font(.caption)
                    .foregroundStyle(.blue)
            }
            if meeting.isTranscribed {
                Image(systemName: "text.quote")
                    .font(.caption)
                    .foregroundStyle(.green)
            }
            if meeting.isSummarized {
                Image(systemName: "sparkles")
                    .font(.caption)
                    .foregroundStyle(.purple)
            }
        }
    }
}
