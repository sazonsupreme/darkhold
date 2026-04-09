import Foundation
import SwiftData

/// Manages SwiftData persistence for all captured data.
/// Provides query helpers for meetings, emails, messages, and todos.
@MainActor
final class LocalStorageService {

    let modelContainer: ModelContainer
    let modelContext: ModelContext

    init() throws {
        let schema = Schema([
            Meeting.self,
            Email.self,
            TeamsMessage.self,
            TodoItem.self,
            WeeklySummary.self
        ])

        let config = ModelConfiguration(
            "Darkhold",
            schema: schema,
            isStoredInMemoryOnly: false,
            allowsSave: true
        )

        modelContainer = try ModelContainer(for: schema, configurations: [config])
        modelContext = modelContainer.mainContext
    }

    // MARK: - Meeting Queries

    func fetchMeetings(from startDate: Date, to endDate: Date) throws -> [Meeting] {
        let predicate = #Predicate<Meeting> { meeting in
            meeting.startTime >= startDate && meeting.startTime <= endDate
        }
        let descriptor = FetchDescriptor(predicate: predicate, sortBy: [SortDescriptor(\.startTime)])
        return try modelContext.fetch(descriptor)
    }

    func fetchUnprocessedMeetings() throws -> [Meeting] {
        let predicate = #Predicate<Meeting> { meeting in
            meeting.isRecorded && !meeting.isSummarized
        }
        let descriptor = FetchDescriptor(predicate: predicate, sortBy: [SortDescriptor(\.startTime)])
        return try modelContext.fetch(descriptor)
    }

    // MARK: - Email Queries

    func fetchEmails(from startDate: Date, to endDate: Date) throws -> [Email] {
        let predicate = #Predicate<Email> { email in
            email.capturedAt >= startDate && email.capturedAt <= endDate
        }
        let descriptor = FetchDescriptor(predicate: predicate, sortBy: [SortDescriptor(\.capturedAt, order: .reverse)])
        return try modelContext.fetch(descriptor)
    }

    func fetchUnprocessedEmails() throws -> [Email] {
        let predicate = #Predicate<Email> { email in
            !email.isProcessed
        }
        let descriptor = FetchDescriptor(predicate: predicate, sortBy: [SortDescriptor(\.capturedAt)])
        return try modelContext.fetch(descriptor)
    }

    // MARK: - Teams Message Queries

    func fetchTeamsMessages(from startDate: Date, to endDate: Date) throws -> [TeamsMessage] {
        let predicate = #Predicate<TeamsMessage> { msg in
            msg.capturedAt >= startDate && msg.capturedAt <= endDate
        }
        let descriptor = FetchDescriptor(predicate: predicate, sortBy: [SortDescriptor(\.capturedAt, order: .reverse)])
        return try modelContext.fetch(descriptor)
    }

    // MARK: - Todo Queries

    func fetchOpenTodos() throws -> [TodoItem] {
        let predicate = #Predicate<TodoItem> { item in
            item.status == .pending || item.status == .inProgress
        }
        let descriptor = FetchDescriptor(predicate: predicate, sortBy: [SortDescriptor(\.priority, order: .reverse)])
        return try modelContext.fetch(descriptor)
    }

    func fetchTodosForWeek(of date: Date) throws -> [TodoItem] {
        let calendar = Calendar.current
        guard let weekStart = calendar.dateInterval(of: .weekOfYear, for: date)?.start else { return [] }
        let weekEnd = calendar.date(byAdding: .day, value: 7, to: weekStart)!

        let predicate = #Predicate<TodoItem> { item in
            item.createdAt >= weekStart && item.createdAt < weekEnd
        }
        let descriptor = FetchDescriptor(predicate: predicate, sortBy: [SortDescriptor(\.createdAt)])
        return try modelContext.fetch(descriptor)
    }

    // MARK: - Weekly Summary

    func fetchWeeklySummary(for date: Date) throws -> WeeklySummary? {
        let calendar = Calendar.current
        guard let weekStart = calendar.dateInterval(of: .weekOfYear, for: date)?.start else { return nil }

        let predicate = #Predicate<WeeklySummary> { summary in
            summary.weekStartDate == weekStart
        }
        let descriptor = FetchDescriptor(predicate: predicate)
        return try modelContext.fetch(descriptor).first
    }

    // MARK: - Save

    func save() throws {
        try modelContext.save()
    }
}
