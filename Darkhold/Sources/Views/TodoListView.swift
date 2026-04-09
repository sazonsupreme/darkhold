import SwiftUI
import SwiftData

/// Displays auto-extracted and manually created to-do items.
struct TodoListView: View {

    @Environment(TodoViewModel.self) private var viewModel
    @Query(sort: \TodoItem.priority, order: .reverse) private var allTodos: [TodoItem]
    @State private var filter: TodoFilter = .open
    @State private var showingAddSheet = false

    enum TodoFilter: String, CaseIterable {
        case open = "Open"
        case completed = "Completed"
        case all = "All"
    }

    private var filteredTodos: [TodoItem] {
        switch filter {
        case .open:
            return allTodos.filter { $0.status == .pending || $0.status == .inProgress }
        case .completed:
            return allTodos.filter { $0.status == .completed || $0.status == .verified }
        case .all:
            return allTodos
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Filter bar
            Picker("Filter", selection: $filter) {
                ForEach(TodoFilter.allCases, id: \.self) { f in
                    Text(f.rawValue).tag(f)
                }
            }
            .pickerStyle(.segmented)
            .padding()

            // Todo list
            List {
                if filteredTodos.isEmpty {
                    ContentUnavailableView(
                        filter == .open ? "No Open Items" : "No Items",
                        systemImage: "checklist.checked",
                        description: Text("Action items are automatically extracted from meetings, emails, and Teams messages.")
                    )
                } else {
                    ForEach(filteredTodos) { item in
                        TodoRow(item: item, onToggle: {
                            viewModel.toggleTodoStatus(item)
                        })
                    }
                }
            }
        }
        .navigationTitle("To-Dos (\(filteredTodos.count))")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Add", systemImage: "plus") {
                    showingAddSheet = true
                }
            }
            ToolbarItem(placement: .primaryAction) {
                Button("Export", systemImage: "square.and.arrow.up") {
                    viewModel.exportTodos()
                }
            }
        }
        .sheet(isPresented: $showingAddSheet) {
            AddTodoSheet()
        }
    }
}

struct TodoRow: View {
    let item: TodoItem
    let onToggle: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Button(action: onToggle) {
                Image(systemName: item.status == .completed || item.status == .verified
                      ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(item.status == .completed ? .green : .secondary)
                    .font(.title3)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 4) {
                Text(item.title)
                    .strikethrough(item.status == .completed || item.status == .verified)
                    .foregroundStyle(item.status == .completed ? .secondary : .primary)

                HStack(spacing: 8) {
                    // Priority badge
                    Text(item.priority.label)
                        .font(.caption2)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(priorityColor.opacity(0.15), in: Capsule())
                        .foregroundStyle(priorityColor)

                    // Source badge
                    Text(item.source.rawValue.replacingOccurrences(of: "_", with: " "))
                        .font(.caption2)
                        .foregroundStyle(.secondary)

                    if item.isAutoExtracted {
                        Image(systemName: "sparkles")
                            .font(.caption2)
                            .foregroundStyle(.purple)
                    }

                    if let due = item.dueDate {
                        Text(due, style: .date)
                            .font(.caption2)
                            .foregroundStyle(due < Date() ? .red : .secondary)
                    }
                }

                if let details = item.details {
                    Text(details)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
        }
        .padding(.vertical, 2)
    }

    private var priorityColor: Color {
        switch item.priority {
        case .urgent: return .red
        case .high: return .orange
        case .medium: return .blue
        case .low: return .gray
        }
    }
}

struct AddTodoSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(TodoViewModel.self) private var viewModel

    @State private var title = ""
    @State private var details = ""
    @State private var priority: TodoPriority = .medium

    var body: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $title)
                TextField("Details (optional)", text: $details, axis: .vertical)
                    .lineLimit(3...6)
                Picker("Priority", selection: $priority) {
                    ForEach(TodoPriority.allCases, id: \.self) { p in
                        Text(p.label).tag(p)
                    }
                }
            }
            .navigationTitle("Add To-Do")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        viewModel.addTodo(
                            title: title,
                            details: details.isEmpty ? nil : details,
                            priority: priority
                        )
                        dismiss()
                    }
                    .disabled(title.isEmpty)
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 400, minHeight: 300)
        #endif
    }
}
