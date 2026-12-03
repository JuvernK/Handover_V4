import Foundation
@testable import Handover_V4
import Testing

struct LabContextTests {
    @Test(arguments: [
        ("BED-01", "K+", ["Was 3.6 at 00:30", "Target 4–5.2"]),
        ("BED-01", "Creatinine", ["Was 105 at 00:30", "Baseline 98"]),
        ("BED-04", "Tacrolimus Trough", ["Was 5.8 yesterday 06:00", "Target 8–12"])
    ])
    func labContextShowsPreviousResultAndGoal(bed: String, lab name: String, expected: [String]) throws {
        let patient = try #require(PatientDataLoader.load().first { $0.bedNumber == bed })
        let lab = try #require(patient.labs.first { $0.name == name })
        #expect(lab.context == expected)
    }

    @Test func labWithoutExtrasHasNoContext() {
        let lab = LabResult(id: "lab", name: "Hb", value: "9.8", unit: "g/dL", status: .warning, trend: nil)
        #expect(lab.context.isEmpty)
    }
}
