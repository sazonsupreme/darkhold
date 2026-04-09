import SwiftUI

/// Main navigation view with sidebar for all sections.
struct ContentView: View {

    enum Section: String, CaseIterable, Identifiable {
        case dashboard = "Dashboard"
        case meetings = "Meetings"
        case emails = "Emails"
        case teams = "Teams"
        case todos = "To-Dos"
        case weekly = "Weekly Summary"
        case settings = "Settings"

        var id: String { rawValue }

        var icon: String {
            switch self {
            case .dashboard: return "square.grid.2x2"
            case .meetings: return "mic.fill"
            case .emails: return "envelope.fill"
            case .teams: return "bubble.left.and.bubble.right.fill"
            case .todos: return "checklist"
            case .weekly: return "calendar.badge.clock"
            case .settings: return "gear"
            }
        }
    }

    @State private var selectedSection: Section = .dashboard

    var body: some View {
        NavigationSplitView {
            List(Section.allCases, selection: $selectedSection) { section in
                Label(section.rawValue, systemImage: section.icon)
                    .tag(section)
            }
            .navigationTitle("Darkhold")
            #if os(macOS)
            .navigationSplitViewColumnWidth(min: 180, ideal: 200)
            #endif
        } detail: {
            switch selectedSection {
            case .dashboard:
                DashboardView()
            case .meetings:
                MeetingsView()
            case .emails:
                EmailsView()
            case .teams:
                TeamsView()
            case .todos:
                TodoListView()
            case .weekly:
                WeeklySummaryView()
            case .settings:
                SettingsView()
            }
        }
    }
}
