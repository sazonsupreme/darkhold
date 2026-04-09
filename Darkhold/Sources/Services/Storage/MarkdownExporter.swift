import Foundation

/// Exports meetings, summaries, and weekly reports as structured markdown files.
struct MarkdownExporter {

    /// Base directory for all markdown exports.
    static var baseDirectory: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        return docs.appendingPathComponent("Darkhold", isDirectory: true)
    }

    static var meetingsDirectory: URL { baseDirectory.appendingPathComponent("meetings") }
    static var emailsDirectory: URL { baseDirectory.appendingPathComponent("emails") }
    static var teamsDirectory: URL { baseDirectory.appendingPathComponent("teams") }
    static var weeklySummariesDirectory: URL { baseDirectory.appendingPathComponent("weekly") }
    static var todosDirectory: URL { baseDirectory.appendingPathComponent("todos") }
    static var audioDirectory: URL { baseDirectory.appendingPathComponent("audio") }
    static var screenshotsDirectory: URL { baseDirectory.appendingPathComponent("screenshots") }

    /// Ensure all export directories exist.
    static func ensureDirectoriesExist() throws {
        let dirs = [
            baseDirectory, meetingsDirectory, emailsDirectory, teamsDirectory,
            weeklySummariesDirectory, todosDirectory, audioDirectory, screenshotsDirectory
        ]
        for dir in dirs {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
    }

    // MARK: - Meeting Export

    /// Export a meeting transcript and summary as markdown.
    static func exportMeeting(
        title: String,
        date: Date,
        transcript: String,
        summary: String?,
        actionItems: [String]
    ) throws -> URL {
        try ensureDirectoriesExist()

        let dateStr = formatDate(date)
        let filename = "\(dateStr)_\(sanitize(title)).md"
        let fileURL = meetingsDirectory.appendingPathComponent(filename)

        var content = """
        # \(title)

        **Date:** \(DateFormatter.localizedString(from: date, dateStyle: .long, timeStyle: .short))

        ---

        """

        if let summary {
            content += """

            ## Summary

            \(summary)

            """
        }

        if !actionItems.isEmpty {
            content += "\n## Action Items\n\n"
            for item in actionItems {
                content += "- [ ] \(item)\n"
            }
        }

        content += """

        ---

        ## Full Transcript

        \(transcript)
        """

        try content.write(to: fileURL, atomically: true, encoding: .utf8)
        return fileURL
    }

    // MARK: - Email Export

    /// Export a captured email as markdown.
    static func exportEmail(
        subject: String,
        sender: String,
        date: Date,
        body: String,
        summary: String?,
        actionItems: [String]
    ) throws -> URL {
        try ensureDirectoriesExist()

        let dateStr = formatDate(date)
        let filename = "\(dateStr)_\(sanitize(subject)).md"
        let fileURL = emailsDirectory.appendingPathComponent(filename)

        var content = """
        # \(subject)

        **From:** \(sender)
        **Date:** \(DateFormatter.localizedString(from: date, dateStyle: .long, timeStyle: .short))

        ---

        """

        if let summary {
            content += "## Summary\n\n\(summary)\n\n"
        }

        if !actionItems.isEmpty {
            content += "## Action Items\n\n"
            for item in actionItems { content += "- [ ] \(item)\n" }
            content += "\n"
        }

        content += "---\n\n## Original Email\n\n\(body)\n"

        try content.write(to: fileURL, atomically: true, encoding: .utf8)
        return fileURL
    }

    // MARK: - Weekly Summary Export

    /// Export the weekly summary as a standalone markdown file.
    static func exportWeeklySummary(
        weekStart: Date,
        weekEnd: Date,
        content: String
    ) throws -> URL {
        try ensureDirectoriesExist()

        let startStr = formatDate(weekStart)
        let endStr = formatDate(weekEnd)
        let filename = "weekly_\(startStr)_to_\(endStr).md"
        let fileURL = weeklySummariesDirectory.appendingPathComponent(filename)

        try content.write(to: fileURL, atomically: true, encoding: .utf8)
        return fileURL
    }

    // MARK: - Todo List Export

    /// Export current to-do list as a markdown checklist.
    static func exportTodoList(
        items: [(title: String, status: String, source: String, dueDate: String?)]
    ) throws -> URL {
        try ensureDirectoriesExist()

        let dateStr = formatDate(Date())
        let filename = "todos_\(dateStr).md"
        let fileURL = todosDirectory.appendingPathComponent(filename)

        var content = "# To-Do List — \(DateFormatter.localizedString(from: Date(), dateStyle: .long, timeStyle: .none))\n\n"

        let pending = items.filter { $0.status != "completed" }
        let completed = items.filter { $0.status == "completed" }

        if !pending.isEmpty {
            content += "## Outstanding\n\n"
            for item in pending {
                let due = item.dueDate.map { " (due: \($0))" } ?? ""
                content += "- [ ] \(item.title)\(due) — _from: \(item.source)_\n"
            }
            content += "\n"
        }

        if !completed.isEmpty {
            content += "## Completed\n\n"
            for item in completed {
                content += "- [x] \(item.title) — _from: \(item.source)_\n"
            }
        }

        try content.write(to: fileURL, atomically: true, encoding: .utf8)
        return fileURL
    }

    // MARK: - Helpers

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    private static func formatDate(_ date: Date) -> String {
        dateFormatter.string(from: date)
    }

    private static func sanitize(_ name: String) -> String {
        name.components(separatedBy: CharacterSet.alphanumerics.inverted)
            .joined(separator: "-")
            .lowercased()
            .prefix(50)
            .trimmingCharacters(in: CharacterSet(charactersIn: "-"))
    }
}
