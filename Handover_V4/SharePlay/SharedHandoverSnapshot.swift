import Foundation

struct SharedHandoverSnapshot: Codable, Equatable, Sendable {
    var isImmersed = false
    var mode = PresentationMode.dashboard
    var isOrbitViewEnabled = false
    var orbit: OrbitTarget?
    var collapsedSpatialCards: Set<String> = []
    var dashboard = DashboardPresentationState()
    var dashboardOrder = DashboardBoardState()
}

struct SharedHandoverVersion: Codable, Comparable, Sendable {
    var count: Int
    var joinedAt: Date
    var participant: UUID

    func next(joinedAt: Date, participant: UUID) -> Self {
        Self(count: count + 1, joinedAt: joinedAt, participant: participant)
    }

    static func < (lhs: Self, rhs: Self) -> Bool {
        if lhs.count != rhs.count { return lhs.count < rhs.count }
        if lhs.joinedAt != rhs.joinedAt { return lhs.joinedAt > rhs.joinedAt }
        return lhs.participant.uuidString < rhs.participant.uuidString
    }
}

struct SharedHandoverMessage: Codable, Sendable {
    let snapshot: SharedHandoverSnapshot
    let version: SharedHandoverVersion
}
