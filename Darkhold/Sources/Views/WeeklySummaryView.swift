import SwiftUI
import SwiftData

/// Displays and generates weekly summary reports.
struct WeeklySummaryView: View {

    @Query(sort: \WeeklySummary.weekStartDate, order: .reverse) private var summaries: [WeeklySummary]
    @State private var isGenerating = false
    @State private var selectedSummary: WeeklySummary?

    var body: some View {
        List(selection: $selectedSummary) {
            if summaries.isEmpty {
                ContentUnavailableView(
                    "No Weekly Summaries",
                    systemImage: "calendar.badge.clock",
                    description: Text("Weekly summaries are generated automatically on Fridays, or you can generate one manually.")
                )
            } else {
                ForEach(summaries) { summary in
                    WeeklySummaryRow(summary: summary)
                        .tag(summary)
                }
            }
        }
        .navigationTitle("Weekly Summaries")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    Task { await generateSummary() }
                } label: {
                    if isGenerating {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Label("Generate Now", systemImage: "sparkles")
                    }
                }
                .disabled(isGenerating)
            }
        }
    }

    private func generateSummary() async {
        isGenerating = true
        defer { isGenerating = false }
        // TODO: Call SummarizationService.generateWeeklySummary
        // and store result via LocalStorageService
    }
}

struct WeeklySummaryRow: View {
    let summary: WeeklySummary

    private var dateRange: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return "\(formatter.string(from: summary.weekStartDate)) – \(formatter.string(from: summary.weekEndDate))"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(dateRange)
                .font(.headline)

            // Stats row
            HStack(spacing: 16) {
                statLabel("\(summary.meetingCount)", icon: "mic.fill", color: .blue)
                statLabel("\(summary.emailCount)", icon: "envelope.fill", color: .orange)
                statLabel("\(summary.teamsMessageCount)", icon: "bubble.left.fill", color: .green)
                statLabel("\(summary.todoItemsCompleted)/\(summary.todoItemsCreated)", icon: "checkmark.circle", color: .purple)
            }

            if let exec = summary.executiveSummary {
                Text(exec)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
            }

            if !summary.outstandingActions.isEmpty {
                Text("\(summary.outstandingActions.count) outstanding actions")
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            if let generated = summary.generatedAt {
                Text("Generated \(generated, style: .relative) ago")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }

    private func statLabel(_ value: String, icon: String, color: Color) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(color)
            Text(value)
                .font(.caption)
                .monospacedDigit()
        }
    }
}
