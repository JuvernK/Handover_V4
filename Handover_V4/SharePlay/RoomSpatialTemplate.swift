import GroupActivities

enum ParticipantSeating {
    case sideBySide
    case facingDashboard
    case atBed

    init(_ snapshot: SharedHandoverSnapshot) {
        if !snapshot.isImmersed {
            self = .sideBySide
        } else {
            self = snapshot.mode == .spatial ? .atBed : .facingDashboard
        }
    }

    var preference: SpatialTemplatePreference {
        switch self {
        case .sideBySide: .sideBySide
        case .facingDashboard: .custom(RoomSpatialTemplate.facingDashboard)
        case .atBed: .custom(RoomSpatialTemplate.atBed)
        }
    }
}

nonisolated struct RoomSpatialTemplate: SpatialTemplate {
    static let patient = SIMD2<Double>(-0.65, -1.8)
    static let atBed = Self(
        seats: [SIMD2(0, 0), SIMD2(-1, 0), SIMD2(1, 0), SIMD2(-2, 0), SIMD2(-0.5, 1)],
        focus: patient
    )
    // The Dashboard window is the shared app, so it stands at the template origin.
    static let facingDashboard = Self(
        seats: [SIMD2(0, 1.2), SIMD2(-1, 1.2), SIMD2(1, 1.2), SIMD2(-2, 1.2), SIMD2(-3, 1.2)],
        focus: .zero
    )

    /// Offsets in the template's app space: x to the right, z toward the audience, away from the bed.
    let seats: [SIMD2<Double>]
    let focus: SIMD2<Double>

    var elements: [any SpatialTemplateElement] {
        let focus = SpatialTemplateElementPosition.app.offsetBy(x: focus.x, z: focus.y)
        return seats.map {
            SpatialTemplateSeatElement(position: .app.offsetBy(x: $0.x, z: $0.y), direction: .lookingAt(focus))
        }
    }
}
