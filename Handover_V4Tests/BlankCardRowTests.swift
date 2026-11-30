import Foundation
@testable import Handover_V4
import Testing

struct BlankCardRowTests {
    @Test func planItemWithBlankTaskIsBlankEvenWithDueTime() {
        let timed = PlanItem(id: "a", task: "  ", dueTime: Date(), priority: .urgent)
        let empty = PlanItem(id: "b", task: "", dueTime: nil, priority: .routine)
        let task = PlanItem(id: "c", task: "Repeat lactate", dueTime: nil, priority: .routine)

        #expect(timed.isBlank)
        #expect(empty.isBlank)
        #expect(!task.isBlank)
    }

    @Test func lineIsBlankOnlyWhenTypeAndLocationAreBlank() {
        #expect(LineAccess(id: "a", type: "", location: " \n").isBlank)
        #expect(!LineAccess(id: "b", type: "Arterial line", location: "").isBlank)
        #expect(!LineAccess(id: "c", type: " ", location: "Left radial").isBlank)
    }

    @Test func escalationDropsBlankConcernsAndTriggersButKeepsDuplicates() {
        let escalation = EscalationInfo(
            mainConcerns: ["Bleeding", "", "Bleeding"],
            triggers: [" ", "MAP < 65"],
            escalateTo: "ICU Registrar"
        ).displayed

        #expect(escalation.mainConcerns == ["Bleeding", "Bleeding"])
        #expect(escalation.triggers == ["MAP < 65"])
        #expect(escalation.escalateTo == "ICU Registrar")
        #expect(!escalation.isEmpty)
    }

    @Test func escalationWithOnlyBlankEntriesIsEmpty() {
        let escalation = EscalationInfo(mainConcerns: [""], triggers: ["  "], escalateTo: "ICU Registrar")

        #expect(escalation.isEmpty)
        #expect(escalation.displayed.mainConcerns.isEmpty)
        #expect(escalation.displayed.triggers.isEmpty)
    }

    @Test func systemConcernsDropBlankEntries() {
        let assessment = SystemAssessment(
            id: "s", system: .renal, summary: "Oliguric", concerns: ["", "Rising creatinine", "\t"]
        )

        #expect(assessment.displayedConcerns == ["Rising creatinine"])
    }

    @Test func bed05BlankPlanAndLineRowsAreHidden() throws {
        let patient = try #require(PatientDataLoader.load().first { $0.bedNumber == "BED-05" })

        #expect(patient.plan.count == 2)
        #expect(patient.displayedPlan.map(\.task) == ["Demo ward round item"])
        #expect(patient.lines.count == 2)
        #expect(patient.displayedLines.map(\.type) == ["Peripheral IV"])
    }
}
