import SwiftUI
import SwiftData

/// Displays Teams messages captured via screen reading.
struct TeamsView: View {

    @Query(sort: \TeamsMessage.capturedAt, order: .reverse) private var messages: [TeamsMessage]

    var body: some View {
        List {
            if messages.isEmpty {
                ContentUnavailableView(
                    "No Teams Messages Captured",
                    systemImage: "bubble.left.and.bubble.right",
                    description: Text("Teams messages will appear here when captured via screen reading.")
                )
            } else {
                ForEach(messages) { message in
                    TeamsMessageRow(message: message)
                }
            }
        }
        .navigationTitle("Teams (\(messages.count))")
    }
}

struct TeamsMessageRow: View {
    let message: TeamsMessage

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(message.sender)
                    .font(.headline)
                Spacer()
                Text(message.messageType.rawValue)
                    .font(.caption2)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.accentColor.opacity(0.1), in: Capsule())
                if message.requiresResponse {
                    Image(systemName: "exclamationmark.bubble.fill")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }
            Text(message.channelOrChat)
                .font(.caption)
                .foregroundStyle(.blue)
            Text(message.content)
                .font(.subheadline)
                .lineLimit(3)

            if !message.actionItems.isEmpty {
                Text("\(message.actionItems.count) action items")
                    .font(.caption2)
                    .foregroundStyle(.purple)
            }

            HStack {
                if let summary = message.summary {
                    Text(summary)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
                Text(message.capturedAt, style: .relative)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }
}
