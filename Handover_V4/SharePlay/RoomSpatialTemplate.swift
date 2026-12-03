import GroupActivities

nonisolated struct RoomSpatialTemplate: SpatialTemplate {
    /// Offsets in the template's app space: x to the right, z toward the audience, away from the bed.
    static let seats: [SIMD2<Double>] = [
        SIMD2(0, 0), SIMD2(-1, 0), SIMD2(1, 0), SIMD2(-2, 0), SIMD2(-0.5, 1)
    ]
    static let patient = SIMD2<Double>(-0.65, -1.8)

    var elements: [any SpatialTemplateElement] {
        let patient = SpatialTemplateElementPosition.app.offsetBy(x: Self.patient.x, z: Self.patient.y)
        return Self.seats.map {
            SpatialTemplateSeatElement(position: .app.offsetBy(x: $0.x, z: $0.y), direction: .lookingAt(patient))
        }
    }
}
