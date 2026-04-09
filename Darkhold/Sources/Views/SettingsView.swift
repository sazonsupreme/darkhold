import SwiftUI

/// Configuration for capture schedules, AI models, and storage.
struct SettingsView: View {

    @Environment(DashboardViewModel.self) private var viewModel
    @AppStorage("whisperModelSize") private var whisperModel = "base"
    @AppStorage("llmModel") private var llmModel = "phi3Mini"
    @AppStorage("captureCalendarInterval") private var calendarInterval = 15.0
    @AppStorage("captureEmailInterval") private var emailInterval = 5.0
    @AppStorage("captureTeamsInterval") private var teamsInterval = 5.0
    @AppStorage("processingInterval") private var processingInterval = 10.0
    @AppStorage("weeklySummaryDay") private var weeklySummaryDay = 6
    @AppStorage("weeklySummaryHour") private var weeklySummaryHour = 17
    @AppStorage("schedulerEnabled") private var schedulerEnabled = true

    var body: some View {
        Form {
            // Scheduling Section
            Section("Autonomous Capture Schedule") {
                Toggle("Enable Scheduled Capture", isOn: $schedulerEnabled)

                HStack {
                    Text("Calendar capture every")
                    Spacer()
                    TextField("min", value: $calendarInterval, format: .number)
                        .frame(width: 60)
                        .textFieldStyle(.roundedBorder)
                    Text("minutes")
                }

                HStack {
                    Text("Email capture every")
                    Spacer()
                    TextField("min", value: $emailInterval, format: .number)
                        .frame(width: 60)
                        .textFieldStyle(.roundedBorder)
                    Text("minutes")
                }

                HStack {
                    Text("Teams capture every")
                    Spacer()
                    TextField("min", value: $teamsInterval, format: .number)
                        .frame(width: 60)
                        .textFieldStyle(.roundedBorder)
                    Text("minutes")
                }

                HStack {
                    Text("AI processing every")
                    Spacer()
                    TextField("min", value: $processingInterval, format: .number)
                        .frame(width: 60)
                        .textFieldStyle(.roundedBorder)
                    Text("minutes")
                }

                HStack {
                    Text("Weekly summary")
                    Spacer()
                    Picker("Day", selection: $weeklySummaryDay) {
                        Text("Sunday").tag(1)
                        Text("Monday").tag(2)
                        Text("Tuesday").tag(3)
                        Text("Wednesday").tag(4)
                        Text("Thursday").tag(5)
                        Text("Friday").tag(6)
                        Text("Saturday").tag(7)
                    }
                    .frame(width: 120)
                    Picker("Hour", selection: $weeklySummaryHour) {
                        ForEach(0..<24, id: \.self) { hour in
                            Text("\(hour):00").tag(hour)
                        }
                    }
                    .frame(width: 80)
                }
            }

            // AI Models Section
            Section("AI Models") {
                Picker("Whisper Model (Transcription)", selection: $whisperModel) {
                    ForEach(TranscriptionService.ModelSize.allCases, id: \.rawValue) { size in
                        Text(size.displayName).tag(size.rawValue)
                    }
                }

                Picker("LLM Model (Summarization)", selection: $llmModel) {
                    ForEach(LocalLLMService.RecommendedModel.allCases, id: \.rawValue) { model in
                        Text(model.displayName).tag(model.rawValue)
                    }
                }

                Text("Models are downloaded on first use and run entirely on-device. Larger models are more accurate but use more memory and disk space.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            // Application Targets Section
            Section("Application Names") {
                Text("These must match the exact macOS application names shown in the menu bar for screen capture to work.")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                LabeledContent("Outlook") {
                    Text("Microsoft Outlook")
                        .foregroundStyle(.secondary)
                }
                LabeledContent("Teams") {
                    Text("Microsoft Teams")
                        .foregroundStyle(.secondary)
                }
            }

            // Permissions Section
            Section("Permissions") {
                permissionRow(
                    title: "Screen Recording",
                    description: "Required to capture Outlook and Teams windows",
                    icon: "rectangle.on.rectangle"
                )
                permissionRow(
                    title: "Microphone",
                    description: "Required to record meeting audio",
                    icon: "mic.fill"
                )

                Button("Open System Settings") {
                    #if os(macOS)
                    NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy")!)
                    #endif
                }
            }

            // Storage Section
            Section("Storage") {
                LabeledContent("Data Location") {
                    Text(MarkdownExporter.baseDirectory.path)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Button("Open in Finder") {
                    #if os(macOS)
                    NSWorkspace.shared.open(MarkdownExporter.baseDirectory)
                    #endif
                }

                Button("Export All as Markdown", role: .none) {
                    // TODO: Batch export all data
                }
            }
        }
        .navigationTitle("Settings")
        .formStyle(.grouped)
    }

    private func permissionRow(title: String, description: String, icon: String) -> some View {
        HStack {
            Image(systemName: icon)
                .foregroundStyle(.blue)
                .frame(width: 24)
            VStack(alignment: .leading) {
                Text(title)
                Text(description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
        }
    }
}
