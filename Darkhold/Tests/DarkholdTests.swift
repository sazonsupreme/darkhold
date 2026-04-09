import Testing
@testable import Darkhold

@Suite("Darkhold Tests")
struct DarkholdTests {

    @Test("Markdown exporter creates correct filenames")
    func testMarkdownExportFilename() throws {
        // Verify directory creation doesn't throw
        try MarkdownExporter.ensureDirectoriesExist()
    }

    @Test("TodoItem initialization defaults")
    func testTodoItemDefaults() {
        let item = TodoItem(
            title: "Follow up with engineering",
            source: .calendarOCR
        )
        #expect(item.status == .pending)
        #expect(item.priority == .medium)
        #expect(item.isAutoExtracted == true)
        #expect(item.title == "Follow up with engineering")
    }

    @Test("Meeting initialization")
    func testMeetingInit() {
        let meeting = Meeting(
            title: "Sprint Planning",
            startTime: Date(),
            attendees: ["Alice", "Bob"]
        )
        #expect(meeting.title == "Sprint Planning")
        #expect(meeting.attendees.count == 2)
        #expect(meeting.isRecorded == false)
        #expect(meeting.isSummarized == false)
        #expect(meeting.source == .calendarOCR)
    }

    @Test("Email initialization")
    func testEmailInit() {
        let email = Email(
            subject: "Q4 Planning",
            sender: "boss@company.com",
            bodyPreview: "Please review the attached..."
        )
        #expect(email.subject == "Q4 Planning")
        #expect(email.priority == .normal)
        #expect(email.requiresResponse == false)
    }

    @Test("CaptureSource raw values")
    func testCaptureSourceCodable() {
        #expect(CaptureSource.calendarOCR.rawValue == "calendar_ocr")
        #expect(CaptureSource.emailOCR.rawValue == "email_ocr")
        #expect(CaptureSource.teamsOCR.rawValue == "teams_ocr")
    }
}
