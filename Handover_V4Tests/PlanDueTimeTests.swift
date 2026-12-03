import Foundation
@testable import Handover_V4
import Testing

struct PlanDueTimeTests {
    @Test(arguments: [
        ("2026-04-28T10:00:00+10:00", "10:00"),
        ("2026-04-27T23:30:00Z", "09:30"),
        ("2026-04-28T15:00:00Z", "01:00")
    ])
    func dueTimeShowsWardClockTimeWhateverTheDeviceTimeZone(dueAt: String, expected: String) throws {
        let dueTime = try #require(ISO8601DateFormatter().date(from: dueAt))
        let item = PlanItem(id: "plan", task: "Repeat lactate", dueTime: dueTime, priority: .routine)
        #expect(item.dueTimeDisplay == expected)
    }

    @Test func itemsWithoutADueTimeShowNone() {
        #expect(PlanItem(id: "plan", task: "Mobilise", dueTime: nil, priority: .routine).dueTimeDisplay == nil)
    }
}
