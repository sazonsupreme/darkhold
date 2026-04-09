import SwiftUI
import SwiftData

/// Displays emails captured via screen reading from Outlook.
struct EmailsView: View {

    @Query(sort: \Email.capturedAt, order: .reverse) private var emails: [Email]
    @State private var selectedEmail: Email?

    var body: some View {
        List(selection: $selectedEmail) {
            if emails.isEmpty {
                ContentUnavailableView(
                    "No Emails Captured",
                    systemImage: "envelope.open",
                    description: Text("Emails will appear here when captured from Outlook via screen reading.")
                )
            } else {
                ForEach(emails) { email in
                    EmailRow(email: email)
                        .tag(email)
                }
            }
        }
        .navigationTitle("Emails (\(emails.count))")
    }
}

struct EmailRow: View {
    let email: Email

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                if email.requiresResponse {
                    Image(systemName: "arrowshape.turn.up.left.fill")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
                Text(email.sender)
                    .font(.headline)
                    .lineLimit(1)
                Spacer()
                priorityBadge
            }
            Text(email.subject)
                .font(.subheadline)
                .lineLimit(1)
            Text(email.bodyPreview)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)

            HStack {
                if let summary = email.summary {
                    Text(summary)
                        .font(.caption2)
                        .foregroundStyle(.purple)
                        .lineLimit(1)
                }
                Spacer()
                Text(email.capturedAt, style: .relative)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }

    private var priorityBadge: some View {
        Group {
            switch email.priority {
            case .urgent:
                Text("URGENT")
                    .font(.caption2)
                    .fontWeight(.bold)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(.red, in: Capsule())
            case .high:
                Text("HIGH")
                    .font(.caption2)
                    .foregroundStyle(.orange)
            case .normal:
                EmptyView()
            case .low:
                Text("low")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
