import Foundation
@testable import Handover_V4
import Testing

struct PatientLengthOfStayTests {
    @Test(arguments: [
        ("2026-04-26T15:00:00Z", 1),
        ("2026-04-26T13:30:00Z", 2),
        ("2026-04-27T18:00:00+10:00", 1),
        ("2026-04-25T14:00:00+10:00", 3)
    ])
    func icuDayCountsWardCalendarDaysWhateverTheDeviceTimeZone(admittedAt: String, expectedDay: Int) throws {
        let patient = try Patient.fixture(replacing: "icuAdmissionDate", with: admittedAt)
        #expect(patient.lengthOfStay == expectedDay)
        #expect(patient.lengthOfStayDisplay == "ICU Day \(expectedDay)")
    }
}
