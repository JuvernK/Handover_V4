import GroupActivities

/// Seats FaceTime participants at the foot of the bed while the room cards are shown.
/// The room is laid out around the immersive origin, where a solo viewer stands. System templates
/// move that origin away from the participants, which can leave them outside the room's walls.
nonisolated struct RoomSpatialTemplate: SpatialTemplate {
    /// Seat offsets from the immersive origin in metres. Facing the bed, x runs to the right and z away from the bed.
    /// The first seat is the solo viewpoint.
    static let seats: [SIMD2<Double>] = [
        SIMD2(0, 0), SIMD2(-1, 0), SIMD2(1, 0), SIMD2(-2, 0), SIMD2(-0.5, 1)
    ]
    /// The patient on the bed, which every seat faces.
    static let patient = SIMD2<Double>(-0.65, -1.8)

    var elements: [any SpatialTemplateElement] {
        let patient = SpatialTemplateElementPosition.app.offsetBy(x: Self.patient.x, z: Self.patient.y)
        return Self.seats.map {
            SpatialTemplateSeatElement(position: .app.offsetBy(x: $0.x, z: $0.y), direction: .lookingAt(patient))
        }
    }
}
