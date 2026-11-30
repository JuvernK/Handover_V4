@testable import Handover_V4
import Testing

struct BlankPlaceholderTests {
    private func lab(_ id: String, value: String, status: VitalStatus) -> LabResult {
        LabResult(id: id, name: id, value: value, unit: "mmol/L", status: status, trend: nil)
    }

    @Test func blankFamilyContactUsesPlaceholder() {
        let blank = FamilyInfo(primaryContact: " \n", presentAtBedside: false, notes: "")
        let named = FamilyInfo(primaryContact: "Wife", presentAtBedside: true, notes: "")

        #expect(blank.displayedContact == "No contact recorded")
        #expect(named.displayedContact == "Wife")
    }

    @Test func whitespaceLabValueHasNoValue() {
        #expect(!lab("a", value: "", status: .normal).hasValue)
        #expect(!lab("b", value: "  ", status: .warning).hasValue)
        #expect(lab("c", value: "4.1", status: .normal).hasValue)
    }

    @Test func blankLineTypeUsesPlaceholder() {
        #expect(LineAccess(id: "a", type: " ", location: "Left radial").displayedType == "Type not recorded")
        #expect(LineAccess(id: "b", type: "Arterial line", location: "").displayedType == "Arterial line")
    }

    @Test func bed05MissingCreatinineIsNotReportedAsNormal() throws {
        let patient = try #require(PatientDataLoader.load().first { $0.bedNumber == "BED-05" })

        #expect(patient.abnormalLabs.map(\.name) == ["Creatinine"])
    }

    @Test func flaggedAndMissingLabsNeedAttention() {
        #expect(!lab("normal", value: "4.1", status: .normal).needsAttention)
        #expect(lab("warning", value: "5.9", status: .warning).needsAttention)
        #expect(lab("missing", value: "", status: .normal).needsAttention)
    }
}
