import Foundation
import Combine

/// Manages autonomous, scheduled execution of capture and processing tasks.
/// Runs on configurable intervals to capture calendar, email, and Teams data,
/// and processes/summarizes new content in the background.
@MainActor
@Observable
final class SchedulerService {

    // MARK: - Configuration

    struct ScheduleConfig: Codable, Sendable {
        var calendarCaptureInterval: TimeInterval  // seconds
        var emailCaptureInterval: TimeInterval
        var teamsCaptureInterval: TimeInterval
        var processingInterval: TimeInterval        // summarize new items
        var weeklySummaryDay: Int                    // 1=Sunday, 6=Friday
        var weeklySummaryHour: Int                   // Hour of day (0-23)
        var isEnabled: Bool

        static let `default` = ScheduleConfig(
            calendarCaptureInterval: 15 * 60,   // 15 minutes
            emailCaptureInterval: 5 * 60,       // 5 minutes
            teamsCaptureInterval: 5 * 60,       // 5 minutes
            processingInterval: 10 * 60,        // 10 minutes
            weeklySummaryDay: 6,                // Friday
            weeklySummaryHour: 17,              // 5 PM
            isEnabled: true
        )
    }

    enum TaskType: String, CaseIterable, Sendable {
        case calendarCapture = "Calendar Capture"
        case emailCapture = "Email Capture"
        case teamsCapture = "Teams Capture"
        case processing = "AI Processing"
        case weeklySummary = "Weekly Summary"
    }

    struct TaskStatus: Identifiable, Sendable {
        let id: TaskType
        var lastRun: Date?
        var nextRun: Date?
        var isRunning: Bool
        var lastError: String?
        var itemsProcessed: Int
    }

    // MARK: - State

    var config: ScheduleConfig = .default
    var taskStatuses: [TaskType: TaskStatus] = [:]
    var isRunning = false

    private var calendarTimer: Timer?
    private var emailTimer: Timer?
    private var teamsTimer: Timer?
    private var processingTimer: Timer?
    private var weeklySummaryTimer: Timer?

    // Services
    private let calendarReader = CalendarVisionReader()
    private let emailReader = EmailVisionReader()
    private let teamsReader = TeamsVisionReader()
    private let summarizer = SummarizationService()

    init() {
        // Initialize task statuses
        for taskType in TaskType.allCases {
            taskStatuses[taskType] = TaskStatus(
                id: taskType,
                isRunning: false,
                itemsProcessed: 0
            )
        }
    }

    // MARK: - Start / Stop

    /// Start all scheduled tasks.
    func start() {
        guard config.isEnabled else { return }
        isRunning = true

        // Calendar capture timer
        calendarTimer = Timer.scheduledTimer(
            withTimeInterval: config.calendarCaptureInterval,
            repeats: true
        ) { [weak self] _ in
            Task { @MainActor in
                await self?.runCalendarCapture()
            }
        }

        // Email capture timer
        emailTimer = Timer.scheduledTimer(
            withTimeInterval: config.emailCaptureInterval,
            repeats: true
        ) { [weak self] _ in
            Task { @MainActor in
                await self?.runEmailCapture()
            }
        }

        // Teams capture timer
        teamsTimer = Timer.scheduledTimer(
            withTimeInterval: config.teamsCaptureInterval,
            repeats: true
        ) { [weak self] _ in
            Task { @MainActor in
                await self?.runTeamsCapture()
            }
        }

        // Processing timer (summarize new content)
        processingTimer = Timer.scheduledTimer(
            withTimeInterval: config.processingInterval,
            repeats: true
        ) { [weak self] _ in
            Task { @MainActor in
                await self?.runProcessing()
            }
        }

        // Weekly summary — check every hour if it's time
        weeklySummaryTimer = Timer.scheduledTimer(
            withTimeInterval: 3600,
            repeats: true
        ) { [weak self] _ in
            Task { @MainActor in
                self?.checkWeeklySummary()
            }
        }

        // Run initial captures
        Task {
            await runCalendarCapture()
            await runEmailCapture()
            await runTeamsCapture()
        }
    }

    /// Stop all scheduled tasks.
    func stop() {
        isRunning = false
        calendarTimer?.invalidate()
        emailTimer?.invalidate()
        teamsTimer?.invalidate()
        processingTimer?.invalidate()
        weeklySummaryTimer?.invalidate()
    }

    /// Run a single task type on demand.
    func runNow(_ taskType: TaskType) async {
        switch taskType {
        case .calendarCapture: await runCalendarCapture()
        case .emailCapture: await runEmailCapture()
        case .teamsCapture: await runTeamsCapture()
        case .processing: await runProcessing()
        case .weeklySummary: await generateWeeklySummary()
        }
    }

    // MARK: - Task Implementations

    private func runCalendarCapture() async {
        updateStatus(.calendarCapture, isRunning: true)
        do {
            let entries = try await calendarReader.readCalendar()
            updateStatus(.calendarCapture, isRunning: false, itemsProcessed: entries.count)
            // TODO: Store entries in SwiftData via LocalStorageService
        } catch {
            updateStatus(.calendarCapture, isRunning: false, error: error.localizedDescription)
        }
    }

    private func runEmailCapture() async {
        updateStatus(.emailCapture, isRunning: true)
        do {
            let emails = try await emailReader.readInbox()
            updateStatus(.emailCapture, isRunning: false, itemsProcessed: emails.count)
            // TODO: Store emails in SwiftData, deduplicate against existing
        } catch {
            updateStatus(.emailCapture, isRunning: false, error: error.localizedDescription)
        }
    }

    private func runTeamsCapture() async {
        updateStatus(.teamsCapture, isRunning: true)
        do {
            let messages = try await teamsReader.readCurrentChat()
            updateStatus(.teamsCapture, isRunning: false, itemsProcessed: messages.count)
            // TODO: Store messages in SwiftData, deduplicate
        } catch {
            updateStatus(.teamsCapture, isRunning: false, error: error.localizedDescription)
        }
    }

    private func runProcessing() async {
        updateStatus(.processing, isRunning: true)
        // TODO: Fetch unprocessed items from LocalStorageService
        // For each: run summarization, extract action items, update records
        updateStatus(.processing, isRunning: false, itemsProcessed: 0)
    }

    private func checkWeeklySummary() {
        let calendar = Calendar.current
        let now = Date()
        let weekday = calendar.component(.weekday, from: now)
        let hour = calendar.component(.hour, from: now)

        if weekday == config.weeklySummaryDay && hour == config.weeklySummaryHour {
            Task { await generateWeeklySummary() }
        }
    }

    private func generateWeeklySummary() async {
        updateStatus(.weeklySummary, isRunning: true)
        // TODO: Gather all data for the week from LocalStorageService
        // Run summarizer.generateWeeklySummary(...)
        // Export via MarkdownExporter
        updateStatus(.weeklySummary, isRunning: false, itemsProcessed: 1)
    }

    // MARK: - Status Updates

    private func updateStatus(_ task: TaskType, isRunning: Bool, itemsProcessed: Int = 0, error: String? = nil) {
        var status = taskStatuses[task] ?? TaskStatus(id: task, isRunning: false, itemsProcessed: 0)
        status.isRunning = isRunning
        if !isRunning {
            status.lastRun = Date()
            status.itemsProcessed += itemsProcessed
        }
        status.lastError = error
        taskStatuses[task] = status
    }

    // MARK: - Config Persistence

    private static let configKey = "darkhold_scheduler_config"

    func saveConfig() {
        if let data = try? JSONEncoder().encode(config) {
            UserDefaults.standard.set(data, forKey: Self.configKey)
        }
    }

    func loadConfig() {
        if let data = UserDefaults.standard.data(forKey: Self.configKey),
           let saved = try? JSONDecoder().decode(ScheduleConfig.self, from: data) {
            config = saved
        }
    }
}
