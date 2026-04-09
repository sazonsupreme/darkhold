import Foundation

/// Uses the local LLM to summarize meetings, emails, and messages,
/// extract action items, and generate weekly summaries.
actor SummarizationService {

    private let llm = LocalLLMService()

    /// Ensure the model is loaded before any summarization.
    func ensureModelLoaded() async throws {
        if await !llm.isModelLoaded {
            try await llm.loadModel(.phi3Mini)
        }
    }

    // MARK: - Meeting Summarization

    /// Summarize a meeting transcript and extract action items.
    func summarizeMeeting(title: String, transcript: String) async throws -> MeetingSummaryResult {
        try await ensureModelLoaded()

        let summary = try await llm.chat(
            system: """
            You are a meeting notes assistant. Given a meeting transcript, produce a concise summary with:
            1. Key Discussion Points (3-5 bullets)
            2. Decisions Made
            3. Action Items (with owner if mentioned, format: "- [ ] Action item @owner")
            4. Follow-ups Needed
            Be concise and factual. Use markdown formatting.
            """,
            user: "Meeting: \(title)\n\nTranscript:\n\(transcript)",
            maxTokens: 1024
        )

        let actionItems = try await llm.chat(
            system: """
            Extract ONLY the action items from this meeting transcript.
            Return each on its own line in the format: "ACTION: [description] | OWNER: [name or "unassigned"] | DUE: [date or "TBD"]"
            If no action items exist, return "NONE".
            """,
            user: transcript,
            maxTokens: 512
        )

        return MeetingSummaryResult(
            summary: summary,
            actionItems: parseActionItems(actionItems)
        )
    }

    // MARK: - Email Summarization

    /// Summarize an email and determine if it requires a response.
    func summarizeEmail(subject: String, sender: String, body: String) async throws -> EmailSummaryResult {
        try await ensureModelLoaded()

        let result = try await llm.chat(
            system: """
            You are an email assistant. Analyze this email and provide:
            1. One-sentence summary
            2. Action required: YES or NO
            3. Priority: URGENT, HIGH, NORMAL, or LOW
            4. If action required, list specific action items
            5. Suggested response (one sentence) if a reply is needed
            Format as structured text with clear labels.
            """,
            user: "From: \(sender)\nSubject: \(subject)\n\nBody:\n\(body)",
            maxTokens: 512
        )

        return EmailSummaryResult(
            summary: result,
            requiresResponse: result.localizedCaseInsensitiveContains("action required: yes"),
            priority: parsePriority(result)
        )
    }

    // MARK: - Teams Message Summarization

    /// Summarize a batch of Teams messages from a chat or channel.
    func summarizeTeamsMessages(_ messages: [(sender: String, content: String)]) async throws -> String {
        try await ensureModelLoaded()

        let formatted = messages.map { "[\($0.sender)]: \($0.content)" }.joined(separator: "\n")

        return try await llm.chat(
            system: """
            Summarize this Teams conversation. Include:
            1. Main topic/purpose
            2. Key points discussed
            3. Any requests or action items directed at me
            4. Anything that needs a response
            Be concise — 3-5 bullets maximum.
            """,
            user: formatted,
            maxTokens: 512
        )
    }

    // MARK: - Weekly Summary Generation

    /// Generate a weekly summary from all captured data.
    func generateWeeklySummary(
        meetings: [(title: String, summary: String)],
        emails: [(subject: String, summary: String)],
        teamsMessages: [(chat: String, summary: String)],
        openTodos: [(title: String, source: String)],
        completedTodos: [(title: String, source: String)]
    ) async throws -> String {
        try await ensureModelLoaded()

        var context = "# Weekly Activity Data\n\n"

        context += "## Meetings (\(meetings.count))\n"
        for m in meetings { context += "- **\(m.title)**: \(m.summary)\n" }

        context += "\n## Emails Processed (\(emails.count))\n"
        for e in emails { context += "- **\(e.subject)**: \(e.summary)\n" }

        context += "\n## Teams Conversations (\(teamsMessages.count))\n"
        for t in teamsMessages { context += "- **\(t.chat)**: \(t.summary)\n" }

        context += "\n## Completed Tasks (\(completedTodos.count))\n"
        for t in completedTodos { context += "- \(t.title) (from: \(t.source))\n" }

        context += "\n## Outstanding Tasks (\(openTodos.count))\n"
        for t in openTodos { context += "- \(t.title) (from: \(t.source))\n" }

        return try await llm.chat(
            system: """
            You are a weekly summary assistant for a Product Manager. Generate a structured weekly summary with:

            # Weekly Summary — [date range]

            ## Executive Summary
            2-3 sentence overview of the week.

            ## Key Meetings & Decisions
            Bullet points of the most important meetings and what was decided.

            ## Communication Highlights
            Notable emails and Teams conversations that need attention.

            ## Progress Report
            - Tasks completed this week
            - Tasks still in progress

            ## Outstanding Action Items
            Prioritized list of open items with owners and deadlines.

            ## Upcoming Deadlines & Risks
            Items due next week or at risk of slipping.

            ## Recommendations
            1-2 suggestions for next week's priorities.

            Use markdown formatting. Be concise and actionable.
            """,
            user: context,
            maxTokens: 2048
        )
    }

    // MARK: - Action Item Extraction

    /// Extract action items from any text (meeting notes, emails, messages).
    func extractActionItems(from text: String, source: String) async throws -> [ExtractedAction] {
        try await ensureModelLoaded()

        let result = try await llm.chat(
            system: """
            Extract action items from the following text. For each action item, provide:
            - TASK: What needs to be done
            - OWNER: Who should do it (or "me" if directed at the reader, "unassigned" if unclear)
            - PRIORITY: URGENT, HIGH, MEDIUM, or LOW
            - DUE: Deadline if mentioned, otherwise "TBD"

            Format each item on its own line as:
            TASK: [task] | OWNER: [owner] | PRIORITY: [priority] | DUE: [due]

            If no action items, return "NONE".
            """,
            user: text,
            maxTokens: 512
        )

        return parseExtractedActions(result, source: source)
    }

    // MARK: - Parsing Helpers

    private func parseActionItems(_ raw: String) -> [String] {
        if raw.trimmingCharacters(in: .whitespacesAndNewlines).uppercased() == "NONE" {
            return []
        }
        return raw
            .components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && $0.contains("ACTION:") }
    }

    private func parsePriority(_ text: String) -> EmailPriority {
        let upper = text.uppercased()
        if upper.contains("PRIORITY: URGENT") { return .urgent }
        if upper.contains("PRIORITY: HIGH") { return .high }
        if upper.contains("PRIORITY: LOW") { return .low }
        return .normal
    }

    private func parseExtractedActions(_ raw: String, source: String) -> [ExtractedAction] {
        if raw.trimmingCharacters(in: .whitespacesAndNewlines).uppercased() == "NONE" {
            return []
        }
        return raw
            .components(separatedBy: "\n")
            .filter { $0.contains("TASK:") }
            .compactMap { line -> ExtractedAction? in
                let parts = line.components(separatedBy: "|").reduce(into: [String: String]()) { dict, part in
                    let kv = part.components(separatedBy: ":").map { $0.trimmingCharacters(in: .whitespaces) }
                    if kv.count >= 2 { dict[kv[0].uppercased()] = kv.dropFirst().joined(separator: ":").trimmingCharacters(in: .whitespaces) }
                }
                guard let task = parts["TASK"] else { return nil }
                return ExtractedAction(
                    task: task,
                    owner: parts["OWNER"] ?? "unassigned",
                    priority: parts["PRIORITY"] ?? "MEDIUM",
                    due: parts["DUE"] ?? "TBD",
                    source: source
                )
            }
    }
}

// MARK: - Result Types

struct MeetingSummaryResult: Sendable {
    let summary: String
    let actionItems: [String]
}

struct EmailSummaryResult: Sendable {
    let summary: String
    let requiresResponse: Bool
    let priority: EmailPriority
}

struct ExtractedAction: Sendable {
    let task: String
    let owner: String
    let priority: String
    let due: String
    let source: String
}
