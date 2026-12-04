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

    @Test func olderPreviousResultShowsItsDate() throws {
        var lab = LabResult(id: "lab", name: "ALT", value: "420", unit: "U/L", status: .warning, trend: nil)
        lab.previousValue = "510"
        lab.previousTimestamp = try #require(ISO8601DateFormatter().date(from: "2026-04-25T20:00:00Z"))
        #expect(lab.context == ["Was 510 on 26 Apr 06:00"])
    }

    @Test func labWithoutExtrasHasNoContext() {
        let lab = LabResult(id: "lab", name: "Hb", value: "9.8", unit: "g/dL", status: .warning, trend: nil)
        #expect(lab.context.isEmpty)
    }
}

struct FluidBalanceTests {
    @Test func cabgBalanceShowsSignedNetAndUrineRate() throws {
        let patient = try #require(PatientDataLoader.load().first { $0.bedNumber == "BED-01" })
        let balance = try #require(patient.fluidBalance)
        #expect(balance.netMl == balance.intakeMl - balance.outputMl)
        #expect(balance.netDisplay == "+1,210 mL")
        #expect(balance.urineRateDisplay == "Urine 0.8 mL/kg/h")
        #expect(balance.fraction(of: balance.intakeMl) == 1)
        #expect(patient.cardLinkItems[patient.fluidBalanceLinkID]?.card == .vitals)
    }

    @Test func everyCaseHasABalancedRecord() throws {
        for patient in try PatientDataLoader.load() {
            let balance = try #require(patient.fluidBalance, "\(patient.bedNumber)")
            #expect(balance.intake.map(\.millilitres).reduce(0, +) == balance.intakeMl, "\(patient.bedNumber)")
            #expect(balance.outputs.map(\.millilitres).reduce(0, +) == balance.outputMl, "\(patient.bedNumber)")
        }
    }
}
