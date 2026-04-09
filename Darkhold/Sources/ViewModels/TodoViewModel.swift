import SwiftUI
import SwiftData

/// Manages the to-do list — toggling status, adding items, and exporting.
@MainActor
@Observable
final class TodoViewModel {

    var modelContext: ModelContext?

    func toggleTodoStatus(_ item: TodoItem) {
        switch item.status {
        case .pending:
            item.status = .inProgress
        case .inProgress:
            item.status = .completed
            item.completedAt = Date()
        case .completed:
            item.status = .verified
        case .verified, .cancelled:
            break
        }
        try? modelContext?.save()
    }

    func addTodo(title: String, details: String?, priority: TodoPriority) {
        let item = TodoItem(
            title: title,
            details: details,
            source: .manual,
            priority: priority,
            isAutoExtracted: false
        )
        modelContext?.insert(item)
        try? modelContext?.save()
    }

    func deleteTodo(_ item: TodoItem) {
        modelContext?.delete(item)
        try? modelContext?.save()
    }

    func exportTodos() {
        guard let context = modelContext else { return }
        let descriptor = FetchDescriptor<TodoItem>(sortBy: [SortDescriptor(\.priority, order: .reverse)])
        guard let todos = try? context.fetch(descriptor) else { return }

        let items = todos.map { item in
            (
                title: item.title,
                status: item.status.rawValue,
                source: item.source.rawValue,
                dueDate: item.dueDate.map { DateFormatter.localizedString(from: $0, dateStyle: .short, timeStyle: .none) }
            )
        }

        do {
            let url = try MarkdownExporter.exportTodoList(items: items)
            #if os(macOS)
            NSWorkspace.shared.open(url)
            #endif
        } catch {
            print("[TodoViewModel] Export failed: \(error)")
        }
    }
}
