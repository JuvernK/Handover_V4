@testable import Handover_V4
import simd
import Testing

struct RoomSpatialTemplateTests {
    /// Floor of the ICU model in immersive space metres, from the `FloorTile` extent placed by `Immersive.usda`.
    private let floorX = -3.78...2.22
    private let floorZ = -4.25...1.75
    /// Foot of the bed, from the `HospitalBed` extent and its offset in `Immersive.usda`.
    private let bedFootZ = -0.36

    @Test func participantsGatherAtTheBedOnlyWhileRoomCardsShow() {
        #expect(SharedHandoverSnapshot(isImmersed: true, mode: .spatial).showsRoomCards)
        #expect(!SharedHandoverSnapshot(isImmersed: true, mode: .dashboard).showsRoomCards)
        #expect(!SharedHandoverSnapshot(isImmersed: false, mode: .spatial).showsRoomCards)
    }

    @Test func everySeatStandsInsideTheRoomClearOfTheBed() {
        let wallClearance = 0.5
        let bedClearance = 0.3
        for seat in RoomSpatialTemplate.seats {
            #expect(seat.x >= floorX.lowerBound + wallClearance && seat.x <= floorX.upperBound - wallClearance)
            #expect(seat.y >= bedFootZ + bedClearance && seat.y <= floorZ.upperBound - wallClearance)
        }
    }

    @Test func seatsKeepParticipantsAMetreApart() {
        let seats = RoomSpatialTemplate.seats
        #expect(seats.count == 5)
        #expect(seats.first == SIMD2(0, 0))
        for (index, seat) in seats.enumerated() {
            for other in seats.dropFirst(index + 1) {
                #expect(simd_distance(seat, other) >= 1)
            }
        }
    }

    @Test func seatsFaceThePatientOnTheBed() {
        #expect(RoomSpatialTemplate.patient.y < bedFootZ)
        #expect((-1.31 ... -0.01).contains(RoomSpatialTemplate.patient.x))
    }

    @Test func theTemplateOffersOneSeatPerOffset() {
        #expect(RoomSpatialTemplate().elements.count == RoomSpatialTemplate.seats.count)
    }
}
