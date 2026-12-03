import Foundation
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

nonisolated struct FloorOffsetFromSharedApp: Equatable, Sendable {
    static let sharedApp = Self(metresRight: 0, metresTowardAudience: 0)

    let metresRight: Double
    let metresTowardAudience: Double

    func distance(to other: Self) -> Double {
        hypot(metresRight - other.metresRight, metresTowardAudience - other.metresTowardAudience)
    }

    var templatePosition: SpatialTemplateElementPosition {
        .app.offsetBy(x: metresRight, z: metresTowardAudience)
    }
}

nonisolated struct RoomSpatialTemplate: SpatialTemplate {
    typealias Offset = FloorOffsetFromSharedApp

    static let patient = Offset(metresRight: -0.65, metresTowardAudience: -1.8)
    static let dashboardWindow = Offset.sharedApp

    static let atBed = Self(focus: patient, seats: [
        Offset(metresRight: 0, metresTowardAudience: 0),
        Offset(metresRight: -1, metresTowardAudience: 0),
        Offset(metresRight: 1, metresTowardAudience: 0),
        Offset(metresRight: -2, metresTowardAudience: 0),
        Offset(metresRight: -0.5, metresTowardAudience: 1)
    ])
    static let facingDashboard = Self(focus: dashboardWindow, seats: [
        Offset(metresRight: 0, metresTowardAudience: 1.2),
        Offset(metresRight: -1, metresTowardAudience: 1.2),
        Offset(metresRight: 1, metresTowardAudience: 1.2),
        Offset(metresRight: -2, metresTowardAudience: 1.2),
        Offset(metresRight: -3, metresTowardAudience: 1.2)
    ])

    let focus: Offset
    let seats: [Offset]

    var elements: [any SpatialTemplateElement] {
        seats.map {
            SpatialTemplateSeatElement(position: $0.templatePosition, direction: .lookingAt(focus.templatePosition))
        }
    }
}
