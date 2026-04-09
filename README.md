# Darkhold

**A private, on-device "Second Brain" for Product Managers**

Darkhold captures every conversation, request, and follow-up across your Microsoft tools — Outlook Calendar, Outlook Email, and Teams — using **computer vision** (no API keys, no cloud, no data leaves your Mac). It records and transcribes meetings, extracts action items, and generates weekly summaries — all powered by open-source AI running locally.

## Why Computer Vision?

Most productivity tools require OAuth tokens, API keys, or cloud integrations that send your data to third-party servers. Darkhold takes a different approach:

- **Screen capture + OCR** reads directly from your Outlook and Teams windows
- **On-device transcription** via [WhisperKit](https://github.com/argmaxinc/WhisperKit) (open-source Whisper for Apple Silicon)
- **On-device summarization** via [MLX Swift](https://github.com/ml-explore/mlx-swift-examples) (open-source local LLM inference)
- **Zero network calls** for processing — your data never leaves your machine

## Features

### Screen Reading (Computer Vision)
- **Calendar Capture**: Reads meeting titles, times, and attendees from Outlook Calendar window
- **Email Capture**: Reads email subjects, senders, and body text from Outlook inbox
- **Teams Capture**: Reads chat messages, channel posts, and notifications from Teams

### Meeting Recording & Transcription
- **System Audio + Microphone**: Records both sides of any meeting
- **Real-time Transcription**: WhisperKit transcribes audio on-device using Apple Neural Engine
- **Markdown Output**: Every meeting becomes a structured `.md` file

### AI-Powered Summarization
- **Meeting Summaries**: Key points, decisions, and context from each meeting
- **Action Item Extraction**: Automatically identifies to-dos, owners, and deadlines
- **Weekly Rollup**: Aggregates all meetings, emails, and messages into a weekly summary

### Autonomous Operation
- **Scheduled Captures**: Automatically screenshot and OCR your calendar/email/Teams on a schedule
- **Auto-Record Meetings**: Detects when meetings start and begins recording
- **Background Processing**: Transcription and summarization run asynchronously
- **Smart Scheduling**: Configurable intervals (e.g., calendar every 15 min, email every 5 min)

### To-Do Management
- **Auto-extracted Tasks**: From meetings, emails, and Teams messages
- **Priority Scoring**: Based on sender importance, deadline proximity, and mention frequency
- **Status Tracking**: pending → in_progress → completed → verified
- **Weekly Summary Integration**: Outstanding items roll into weekly reports

## Architecture

```
┌─────────────────────────────────────────────────────────┐
│                    Darkhold App (SwiftUI)                │
├──────────┬──────────┬──────────┬──────────┬─────────────┤
│Dashboard │ Meetings │  Emails  │  Todos   │  Settings   │
├──────────┴──────────┴──────────┴──────────┴─────────────┤
│                    ViewModels Layer                      │
├─────────────────────────────────────────────────────────┤
│                    Services Layer                        │
│  ┌─────────────┐ ┌──────────────┐ ┌──────────────────┐  │
│  │Screen Capture│ │Audio Recorder│ │  Local LLM (MLX) │  │
│  │  + OCR       │ │ + WhisperKit │ │  Summarization   │  │
│  └──────┬──────┘ └──────┬───────┘ └────────┬─────────┘  │
│  ┌──────┴──────┐        │                  │            │
│  │Vision Reader│        │                  │            │
│  │• Calendar   │        │                  │            │
│  │• Email      │        │                  │            │
│  │• Teams      │        │                  │            │
│  └─────────────┘        │                  │            │
├─────────────────────────┴──────────────────┴────────────┤
│  ┌─────────────┐ ┌──────────────┐ ┌──────────────────┐  │
│  │  Scheduler   │ │Markdown Store│ │  Local Database   │  │
│  │  (Timers)    │ │  (.md files) │ │  (SwiftData)     │  │
│  └─────────────┘ └──────────────┘ └──────────────────┘  │
└─────────────────────────────────────────────────────────┘
```

## Open-Source Dependencies

| Component | Library | License | Purpose |
|-----------|---------|---------|---------|
| Transcription | [WhisperKit](https://github.com/argmaxinc/WhisperKit) | MIT | On-device speech-to-text via Apple Neural Engine |
| Local LLM | [MLX Swift](https://github.com/ml-explore/mlx-swift) | MIT | On-device LLM inference for summarization |
| LLM Models | [mlx-community](https://huggingface.co/mlx-community) | Various | Pre-quantized models (Llama 3, Mistral, Phi) |
| OCR | Apple Vision Framework | System | On-device text recognition from screenshots |
| Audio | AVFoundation + ScreenCaptureKit | System | Audio capture from mic and system |
| UI | SwiftUI + SwiftData | System | Native macOS/iPadOS interface and persistence |

## Platform Support

| Feature | macOS | iPadOS |
|---------|-------|--------|
| Calendar/Email/Teams OCR | Full (window capture) | Limited (screenshot-based) |
| Meeting Audio Recording | Full (system + mic) | Mic only |
| On-device Transcription | Full | Full |
| Local LLM Summarization | Full | Full (smaller models) |
| Scheduled Background Tasks | Full | Via BackgroundTasks framework |

## Requirements

- macOS 14.0+ (Sonoma) or iPadOS 17.0+
- Apple Silicon (M1 or later) — required for WhisperKit and MLX
- Xcode 15.0+
- ~4GB free storage for AI models

## Privacy & Security

- **No API keys required** — reads screens via macOS accessibility/screen capture permissions
- **No network calls** for data processing — all AI runs on-device
- **No cloud storage** — all data stays in local files and SwiftData
- **Screen Recording permission** required on macOS (System Settings → Privacy → Screen Recording)
- **Microphone permission** required for meeting recording
- **Accessibility permission** may be needed for window enumeration

## Getting Started

1. Clone the repository
2. Open `Darkhold/Package.swift` in Xcode
3. Build and run (⌘R)
4. Grant permissions when prompted (Screen Recording, Microphone)
5. Models will download on first launch (~2GB for Whisper, ~2GB for LLM)

## Project Structure

```
Darkhold/
├── Package.swift                    # Swift Package with dependencies
├── Sources/
│   ├── DarkholdApp.swift           # App entry point
│   ├── Models/
│   │   ├── Meeting.swift           # Meeting data model
│   │   ├── Email.swift             # Email data model
│   │   ├── TeamsMessage.swift      # Teams message model
│   │   ├── TodoItem.swift          # To-do item model
│   │   └── WeeklySummary.swift     # Weekly summary model
│   ├── Services/
│   │   ├── ScreenCapture/
│   │   │   ├── ScreenCaptureService.swift  # Window/screen capture
│   │   │   └── OCRService.swift            # Vision framework OCR
│   │   ├── Vision/
│   │   │   ├── CalendarVisionReader.swift  # Parse Outlook Calendar UI
│   │   │   ├── EmailVisionReader.swift     # Parse Outlook Email UI
│   │   │   └── TeamsVisionReader.swift     # Parse Teams UI
│   │   ├── Audio/
│   │   │   ├── AudioRecorderService.swift  # Mic + system audio capture
│   │   │   └── TranscriptionService.swift  # WhisperKit transcription
│   │   ├── AI/
│   │   │   ├── LocalLLMService.swift       # MLX model loading & inference
│   │   │   └── SummarizationService.swift  # Meeting/email summarization
│   │   ├── Storage/
│   │   │   ├── MarkdownExporter.swift      # Export to .md files
│   │   │   └── LocalStorageService.swift   # SwiftData persistence
│   │   └── Scheduling/
│   │       └── SchedulerService.swift      # Autonomous task scheduling
│   ├── Views/
│   │   ├── ContentView.swift               # Main navigation
│   │   ├── DashboardView.swift             # Overview dashboard
│   │   ├── MeetingsView.swift              # Meeting list & detail
│   │   ├── EmailsView.swift                # Captured emails
│   │   ├── TodoListView.swift              # Action items
│   │   ├── WeeklySummaryView.swift         # Weekly rollup
│   │   └── SettingsView.swift              # Configuration
│   └── ViewModels/
│       ├── DashboardViewModel.swift        # Dashboard logic
│       ├── MeetingViewModel.swift          # Meeting management
│       └── TodoViewModel.swift             # To-do management
└── Tests/
    └── DarkholdTests.swift                 # Unit tests
```

## License

MIT — See [LICENSE](LICENSE) for details.
