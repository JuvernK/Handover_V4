@testable import Handover_V4
import Foundation
import GroupActivities
import Testing

struct RoomSpatialTemplateTests {
    private typealias Offset = FloorOffsetFromSharedApp

    private enum ImmersiveUSDA {
        static let floorTileMetresRight = -3.78...2.22
        static let floorTileMetresTowardAudience = -4.25...1.75
        static let hospitalBedFootMetresTowardAudience = -0.36
    }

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
        let floorRight = ImmersiveUSDA.floorTileMetresRight
        let floorTowardAudience = ImmersiveUSDA.floorTileMetresTowardAudience
        let bedFoot = ImmersiveUSDA.hospitalBedFootMetresTowardAudience
        for seat in template.seats {
            #expect(seat.metresRight >= floorRight.lowerBound + wallClearance)
            #expect(seat.metresRight <= floorRight.upperBound - wallClearance)
            #expect(seat.metresTowardAudience >= bedFoot + bedClearance)
            #expect(seat.metresTowardAudience <= floorTowardAudience.upperBound - wallClearance)
        }
    }

    @Test(arguments: templates)
    func seatsKeepParticipantsAMetreApart(template: RoomSpatialTemplate) {
        #expect(template.seats.count == 5)
        #expect(template.elements.count == template.seats.count)
        for (index, seat) in template.seats.enumerated() {
            for other in template.seats.dropFirst(index + 1) {
                #expect(seat.distance(to: other) >= 1)
            }
        }
    }

    @Test func bedsideSeatsStartAtTheSoloViewpointFacingThePatient() {
        let template = RoomSpatialTemplate.atBed
        let patient = RoomSpatialTemplate.patient
        #expect(template.seats.first == Offset.sharedApp)
        #expect(template.focus == patient)
        #expect(patient.metresTowardAudience < ImmersiveUSDA.hospitalBedFootMetresTowardAudience)
        #expect((-1.31 ... -0.01).contains(patient.metresRight))
    }

    @Test func dashboardSeatsStandInFrontOfTheDashboardAndTheFirstThreeReadIt() {
        let template = RoomSpatialTemplate.facingDashboard
        #expect(template.focus == RoomSpatialTemplate.dashboard)
        for seat in template.seats {
            #expect(seat.metresTowardAudience >= 1)
        }
        for seat in template.seats.prefix(3) {
            let degreesOffDashboardNormal = atan2(abs(seat.metresRight), seat.metresTowardAudience) * 180 / .pi
            #expect(degreesOffDashboardNormal <= 45)
        }
    }

    @Test func noWindowIsAssociatedWithTheActivitySoNoneIsPinnedToTheSharedOrigin() {
        #expect(SharePlayTogether().metadata.sceneAssociationBehavior == SceneAssociationBehavior.none)
    }
}
