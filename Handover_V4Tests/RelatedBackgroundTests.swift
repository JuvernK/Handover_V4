@testable import Handover_V4
import Testing

struct RelatedBackgroundTests {
    @Test func displayedDropsBlankListEntries() {
        let background = RelatedBackground(
            pastMedicalHistory: ["Hypertension", "", "  \n"],
            presentingComplaint: "Chest pain",
            socialHistory: [" "],
            relevantContext: ["Lives alone"]
        ).displayed

        #expect(background.presentingComplaint == "Chest pain")
        #expect(background.pastMedicalHistory == ["Hypertension"])
        #expect(background.socialHistory.isEmpty)
        #expect(background.relevantContext == ["Lives alone"])
        #expect(!background.isEmpty)
    }

    @Test func rawBackgroundWithOnlyBlankEntriesIsEmpty() {
        let background = RelatedBackground(
            pastMedicalHistory: ["", " "],
            presentingComplaint: "\n",
            socialHistory: [],
            relevantContext: ["  "]
        )

        #expect(background.isEmpty)
    }

    @Test func displayedIsEmptyWhenEveryFieldIsBlank() {
        let background = RelatedBackground(
            pastMedicalHistory: [""],
            presentingComplaint: "  ",
            socialHistory: [" "],
            relevantContext: []
        ).displayed

        #expect(background.presentingComplaint.isEmpty)
        #expect(background.isEmpty)
    }
}
