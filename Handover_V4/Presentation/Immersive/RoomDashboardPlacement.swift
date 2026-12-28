import Foundation
import simd

nonisolated struct RoomDashboardPlacement: Equatable, Sendable {
    static let eyeHeight: Float = 1.6
    static let home = roomPoint(RoomSpatialTemplate.dashboard)
    static let firstSeat = roomPoint(RoomSpatialTemplate.facingDashboard.seats[0])
    static let scaleMatchingAWindowAtTheSeats = simd_distance(home, firstSeat)

    let offset: SIMD3<Float>
    let viewerStandsAtSeat: Bool

    private var floorShift: SIMD3<Float> { viewerStandsAtSeat ? .zero : Self.home - Self.firstSeat }

    var position: SIMD3<Float> { Self.home + floorShift + offset }

    var orientation: simd_quatf {
        let towardSeat = Self.firstSeat + floorShift - position
        guard hypot(towardSeat.x, towardSeat.z) > 0.01 else { return simd_quatf(angle: 0, axis: [0, 1, 0]) }
        return simd_quatf(angle: atan2(towardSeat.x, towardSeat.z), axis: [0, 1, 0])
    }

    private static func roomPoint(_ floor: FloorOffsetFromSharedApp) -> SIMD3<Float> {
        [Float(floor.metresRight), eyeHeight, Float(floor.metresTowardAudience)]
    }
}
