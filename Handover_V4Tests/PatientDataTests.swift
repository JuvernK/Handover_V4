import Foundation
@testable import Handover_V4
import Testing

struct PatientDataTests {
    @Test func bundledCasesDecodeWithUniqueBeds() throws {
        let patients = try PatientDataLoader.load()
        #expect(patients.map(\.bedNumber) == ["BED-01", "BED-04"])
        #expect(Set(patients.map(\.id)).count == patients.count)
    }

    @Test func everyCaseHasAllFourHandoverSummaries() throws {
        for patient in try PatientDataLoader.load() {
            let summaries = try #require(patient.handoverSummaries, "\(patient.bedNumber)")
            let texts = [summaries.situation, summaries.background, summaries.assessment, summaries.recommendation]
            #expect(texts.allSatisfy { !($0 ?? "").trimmingCharacters(in: .whitespaces).isEmpty },
                    "\(patient.bedNumber)")
        }
    }

    @Test func scheduledMedicationsDecodeApartFromInfusions() throws {
        let patients = try PatientDataLoader.load()
        let cabg = try #require(patients.first { $0.bedNumber == "BED-01" })
        let transplant = try #require(patients.first { $0.bedNumber == "BED-04" })
        #expect(cabg.medications.contains { $0.drugName == "Aspirin" && $0.route == "Oral" })
        let tacrolimus = try #require(transplant.medications.first { $0.drugName == "Tacrolimus" })
        #expect(tacrolimus.isHighAlert)
        #expect(tacrolimus.notes.isNotBlank)
        #expect(!transplant.infusions.contains { $0.drugName == "Tacrolimus" })
    }

    @Test func scheduledMedicationsAreLinkableOnTheInfusionsCard() throws {
        let patient = try #require(PatientDataLoader.load().first)
        let medication = try #require(patient.medications.first)
        let item = try #require(patient.cardLinkItems[medication.id])
        #expect(item.card == .infusions)
        #expect(item.title == medication.drugName)
    }

    @Test func everyVitalHasTwelveHoursOfHistory() throws {
        for patient in try PatientDataLoader.load() {
            #expect(!patient.vitals.isEmpty)
            #expect(patient.vitals.allSatisfy { $0.history.count == 12 }, "\(patient.bedNumber)")
        }
    }

    @Test(arguments: [
        ("John Mitchell", "JM"),
        ("Lim Wei Jian", "LJ"),
        ("Cher", "CH"),
        ("", "?")
    ])
    func initialsUseFirstAndLastName(name: String, expected: String) throws {
        let renamed = try Patient.fixture(replacing: "name", with: name)
        #expect(renamed.initials == expected)
    }

    @Test func vitalRangeDropsTrailingZeroes() {
        let heartRate = vital(history: [76, 88, 102])
        let temperature = vital(history: [36.84, 37.2, 38.06])
        #expect(heartRate.rangeDisplay == "76 – 102")
        #expect(temperature.rangeDisplay == "36.8 – 38.1")
        #expect(vital(history: []).rangeDisplay.isEmpty)
    }

    @Test(arguments: [
        (CodeStatus.fullCode, #"{"type":"fullCode"}"#),
        (CodeStatus.dnr, #"{"type":"dnr"}"#),
        (CodeStatus.custom("No CPR"), #"{"details":"No CPR","type":"custom"}"#)
    ])
    func codeStatusKeepsItsJSONShape(status: CodeStatus, json: String) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        #expect(String(bytes: try encoder.encode(status), encoding: .utf8) == json)
        #expect(try JSONDecoder().decode(CodeStatus.self, from: Data(json.utf8)) == status)
    }

    private func vital(history: [Double]) -> VitalSign {
        VitalSign(id: "v", label: "HR", value: "88", unit: "bpm", status: .normal,
                  timestamp: .now, history: history, trend: .stable)
    }
}
