import SwiftUI

/// Overview dashboard showing status of all systems, recent activity, and quick actions.
struct DashboardView: View {

    @Environment(DashboardViewModel.self) private var viewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Scheduler Status
                schedulerStatusCard

                // Quick Stats
                HStack(spacing: 16) {
                    statCard(title: "Meetings Today", value: "\(viewModel.meetingsToday)", icon: "mic.fill", color: .blue)
                    statCard(title: "Unread Emails", value: "\(viewModel.unprocessedEmails)", icon: "envelope.badge", color: .orange)
                    statCard(title: "Open To-Dos", value: "\(viewModel.openTodos)", icon: "checklist", color: .purple)
                    statCard(title: "Teams Messages", value: "\(viewModel.teamsMessagesToday)", icon: "bubble.left.fill", color: .green)
                }

                // Quick Actions
                quickActionsSection

                // Recent Activity
                recentActivitySection
            }
            .padding()
        }
        .navigationTitle("Dashboard")
        .task { await viewModel.refresh() }
    }

    // MARK: - Scheduler Status

    private var schedulerStatusCard: some View {
        GroupBox {
            HStack {
                VStack(alignment: .leading) {
                    Text("Autonomous Capture")
                        .font(.headline)
                    Text(viewModel.isSchedulerRunning ? "Running — capturing on schedule" : "Stopped")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button(viewModel.isSchedulerRunning ? "Stop" : "Start") {
                    viewModel.toggleScheduler()
                }
                .buttonStyle(.borderedProminent)
                .tint(viewModel.isSchedulerRunning ? .red : .green)
            }
            .padding(.vertical, 4)

            if viewModel.isSchedulerRunning {
                Divider()
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    ForEach(viewModel.taskStatuses, id: \.id) { status in
                        HStack {
                            Circle()
                                .fill(status.isRunning ? .green : (status.lastError != nil ? .red : .gray))
                                .frame(width: 8, height: 8)
                            Text(status.id.rawValue)
                                .font(.caption)
                            Spacer()
                            if let lastRun = status.lastRun {
                                Text(lastRun, style: .relative)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Quick Actions

    private var quickActionsSection: some View {
        GroupBox("Quick Actions") {
            HStack(spacing: 12) {
                actionButton("Capture Calendar", icon: "camera.fill") {
                    Task { await viewModel.captureCalendarNow() }
                }
                actionButton("Capture Emails", icon: "envelope.arrow.triangle.branch") {
                    Task { await viewModel.captureEmailsNow() }
                }
                actionButton("Capture Teams", icon: "bubble.left.and.bubble.right") {
                    Task { await viewModel.captureTeamsNow() }
                }
                actionButton("Record Meeting", icon: "record.circle") {
                    viewModel.startRecording()
                }
            }
        }
    }

    // MARK: - Recent Activity

    private var recentActivitySection: some View {
        GroupBox("Recent Activity") {
            if viewModel.recentActivity.isEmpty {
                Text("No activity yet. Start the scheduler or capture manually.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            } else {
                ForEach(viewModel.recentActivity) { activity in
                    HStack {
                        Image(systemName: activity.icon)
                            .foregroundStyle(activity.color)
                            .frame(width: 24)
                        VStack(alignment: .leading) {
                            Text(activity.title)
                                .font(.body)
                            Text(activity.subtitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(activity.timestamp, style: .relative)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }

    // MARK: - Components

    private func statCard(title: String, value: String, icon: String, color: Color) -> some View {
        GroupBox {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(color)
                Text(value)
                    .font(.title)
                    .fontWeight(.bold)
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
    }

    private func actionButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.title3)
                Text(title)
                    .font(.caption)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
        .buttonStyle(.bordered)
    }
}
