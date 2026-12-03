@testable import Handover_V4
import simd
import Testing

struct RoomSpatialTemplateTests {
    // Metres, from the `FloorTile` and `HospitalBed` extents as placed by `Immersive.usda`.
    private let floorX = -3.78...2.22
    private let floorZ = -4.25...1.75
    private let bedFootZ = -0.36

    private static let templates = [RoomSpatialTemplate.atBed, RoomSpatialTemplate.facingDashboard]

    @Test func seatingFollowsImmersionAndMode() {
        #expect(ParticipantSeating(SharedHandoverSnapshot(isImmersed: false, mode: .dashboard)) == .sideBySide)
        #expect(ParticipantSeating(SharedHandoverSnapshot(isImmersed: false, mode: .spatial)) == .sideBySide)
        #expect(ParticipantSeating(SharedHandoverSnapshot(isImmersed: true, mode: .dashboard)) == .facingDashboard)
        #expect(ParticipantSeating(SharedHandoverSnapshot(isImmersed: true, mode: .spatial)) == .atBed)
    }

    @Test(arguments: templates)
    func everySeatStandsInsideTheRoomClearOfTheBed(template: RoomSpatialTemplate) {
        let wallClearance = 0.5
        let bedClearance = 0.3
        for seat in template.seats {
            #expect(seat.x >= floorX.lowerBound + wallClearance && seat.x <= floorX.upperBound - wallClearance)
            #expect(seat.y >= bedFootZ + bedClearance && seat.y <= floorZ.upperBound - wallClearance)
        }
    }

    @Test(arguments: templates)
    func seatsKeepParticipantsAMetreApart(template: RoomSpatialTemplate) {
        #expect(template.seats.count == 5)
        #expect(template.elements.count == template.seats.count)
        for (index, seat) in template.seats.enumerated() {
            for other in template.seats.dropFirst(index + 1) {
                #expect(simd_distance(seat, other) >= 1)
            }
        }
    }

    @Test func bedsideSeatsStartAtTheSoloViewpointFacingThePatient() {
        let template = RoomSpatialTemplate.atBed
        #expect(template.seats.first == SIMD2(0, 0))
        #expect(template.focus == RoomSpatialTemplate.patient)
        #expect(RoomSpatialTemplate.patient.y < bedFootZ)
        #expect((-1.31 ... -0.01).contains(RoomSpatialTemplate.patient.x))
    }

    @Test func dashboardSeatsStandInFrontOfTheWindowAndTheFirstThreeReadIt() {
        let template = RoomSpatialTemplate.facingDashboard
        #expect(template.focus == .zero)
        for seat in template.seats {
            #expect(seat.y >= 1)
        }
        for seat in template.seats.prefix(3) {
            let degreesOffWindowNormal = atan2(abs(seat.x), seat.y) * 180 / .pi
            #expect(degreesOffWindowNormal <= 45)
        }
    }
}
