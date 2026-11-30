@testable import Handover_V4
import Testing

struct BlankPlaceholderTests {
    @Test func blankFamilyContactUsesPlaceholder() throws {
        let patient = try #require(PatientDataLoader.load().first { $0.bedNumber == "BED-05" })

        #expect(patient.family.displayedContact == "No contact recorded")
    }

    @Test func familyContactIsShownWhenPresent() throws {
        let patient = try #require(PatientDataLoader.load().first { $0.bedNumber == "BED-01" })

        #expect(patient.family.displayedContact == patient.family.primaryContact)
    }

    @Test func blankLabValueHasNoValue() throws {
        let patient = try #require(PatientDataLoader.load().first { $0.bedNumber == "BED-05" })
        let creatinine = try #require(patient.labs.first { $0.name == "Creatinine" })

        #expect(!creatinine.hasValue)
        let others = patient.labs.filter { $0.name != "Creatinine" }
        #expect(others.allSatisfy { $0.hasValue })
    }

    @Test func blankLineTypeUsesPlaceholder() {
        #expect(LineAccess(id: "a", type: " ", location: "Left radial").displayedType == "Type not recorded")
        #expect(LineAccess(id: "b", type: "Arterial line", location: "").displayedType == "Arterial line")
    }

    @Test func abnormalLabsSkipNormalResults() throws {
        let patient = try #require(PatientDataLoader.load().first { $0.bedNumber == "BED-01" })

        #expect(patient.labs.count == 5)
        #expect(patient.abnormalLabs.count == 4)
        let statuses = patient.abnormalLabs.map(\.status)
        #expect(!statuses.contains(.normal))
    }
}
