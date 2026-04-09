import SwiftUI
import SwiftData

/// Drives the Dashboard view — coordinates scheduler, stats, and quick actions.
@MainActor
@Observable
final class DashboardViewModel {

    // Stats
    var meetingsToday = 0
    var unprocessedEmails = 0
    var openTodos = 0
    var teamsMessagesToday = 0

    // Scheduler
    let scheduler = SchedulerService()
    var isSchedulerRunning: Bool { scheduler.isRunning }
    var taskStatuses: [SchedulerService.TaskStatus] {
        Array(scheduler.taskStatuses.values).sorted { $0.id.rawValue < $1.id.rawValue }
    }

    // Recent Activity
    var recentActivity: [ActivityItem] = []

    // Recording
    private let audioRecorder = AudioRecorderService()

    struct ActivityItem: Identifiable {
        let id = UUID()
        let title: String
        let subtitle: String
        let icon: String
        let color: Color
        let timestamp: Date
    }

    // MARK: - Refresh

    func refresh() async {
        // TODO: Query LocalStorageService for real counts
        // For now, these remain at 0 until data is captured
    }

    // MARK: - Scheduler Control

    func toggleScheduler() {
        if scheduler.isRunning {
            scheduler.stop()
        } else {
            scheduler.loadConfig()
            scheduler.start()
        }
    }

    // MARK: - Quick Actions

    func captureCalendarNow() async {
        await scheduler.runNow(.calendarCapture)
        addActivity(title: "Calendar Captured", subtitle: "Manually triggered", icon: "calendar", color: .blue)
    }

    func captureEmailsNow() async {
        await scheduler.runNow(.emailCapture)
        addActivity(title: "Emails Captured", subtitle: "Manually triggered", icon: "envelope.fill", color: .orange)
    }

    func captureTeamsNow() async {
        await scheduler.runNow(.teamsCapture)
        addActivity(title: "Teams Captured", subtitle: "Manually triggered", icon: "bubble.left.fill", color: .green)
    }

    func startRecording() {
        // Navigate to Meetings view with recording started
        addActivity(title: "Recording Started", subtitle: "Manual recording", icon: "record.circle", color: .red)
    }

    // MARK: - Activity Log

    private func addActivity(title: String, subtitle: String, icon: String, color: Color) {
        let item = ActivityItem(title: title, subtitle: subtitle, icon: icon, color: color, timestamp: Date())
        recentActivity.insert(item, at: 0)
        if recentActivity.count > 50 {
            recentActivity = Array(recentActivity.prefix(50))
        }
    }
}
