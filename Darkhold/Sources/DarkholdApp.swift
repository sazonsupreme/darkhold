import SwiftUI
import SwiftData

/// Darkhold — A private, on-device "Second Brain" for Product Managers.
///
/// Captures meetings, emails, and Teams messages via computer vision,
/// records and transcribes audio, summarizes everything with local AI,
/// and manages action items — all without any data leaving your device.
@main
struct DarkholdApp: App {

    @State private var dashboardViewModel = DashboardViewModel()
    @State private var meetingViewModel = MeetingViewModel()
    @State private var todoViewModel = TodoViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(dashboardViewModel)
                .environment(meetingViewModel)
                .environment(todoViewModel)
                .onAppear {
                    setupTodoContext()
                }
        }
        .modelContainer(for: [
            Meeting.self,
            Email.self,
            TeamsMessage.self,
            TodoItem.self,
            WeeklySummary.self
        ])

        #if os(macOS)
        Settings {
            SettingsView()
                .environment(dashboardViewModel)
        }

        MenuBarExtra("Darkhold", systemImage: "brain.head.profile") {
            MenuBarView()
                .environment(dashboardViewModel)
                .environment(meetingViewModel)
        }
        #endif
    }

    private func setupTodoContext() {
        // TodoViewModel needs the model context from the environment
        // This is set up via the modelContainer modifier
    }
}

// MARK: - Menu Bar (macOS)

#if os(macOS)
struct MenuBarView: View {
    @Environment(DashboardViewModel.self) private var dashboard
    @Environment(MeetingViewModel.self) private var meeting

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Darkhold")
                .font(.headline)

            Divider()

            // Scheduler toggle
            Button(dashboard.isSchedulerRunning ? "Stop Capture" : "Start Capture") {
                dashboard.toggleScheduler()
            }

            Divider()

            // Quick capture buttons
            Button("Capture Calendar Now") {
                Task { await dashboard.captureCalendarNow() }
            }
            Button("Capture Emails Now") {
                Task { await dashboard.captureEmailsNow() }
            }
            Button("Capture Teams Now") {
                Task { await dashboard.captureTeamsNow() }
            }

            Divider()

            // Recording
            if case .recording = meeting.recordingState {
                Button("Stop Recording (\(meeting.recordingDuration))") {
                    Task { await meeting.stopRecording() }
                }
                .foregroundStyle(.red)
            } else {
                Button("Quick Record Meeting") {
                    Task { await meeting.startRecording() }
                }
            }

            Divider()

            Button("Open Darkhold") {
                NSApp.activate(ignoringOtherApps: true)
            }

            Button("Quit") {
                NSApp.terminate(nil)
            }
        }
        .padding(8)
    }
}
#endif
