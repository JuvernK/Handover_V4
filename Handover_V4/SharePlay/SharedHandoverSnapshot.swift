import Foundation

struct SharedHandoverSnapshot: Codable, Equatable, Sendable {
    var isImmersed = false
    var mode = PresentationMode.dashboard
    var isOrbitViewEnabled = false
    var orbit: OrbitTarget?
    var collapsedSpatialCards: Set<String> = []
    var dashboard = DashboardPresentationState()
    var dashboardOrder = DashboardBoardState()
    var links: [CardLink] = []
    /// How far each room card has been dragged from its point of interest, in metres.
    var roomCardOffsets: [String: SIMD3<Float>] = [:]
}

extension SharedHandoverSnapshot {
    /// Snapshots from builds that predate `links` and `roomCardOffsets` still decode,
    /// so mixed builds keep syncing everything else.
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        isImmersed = try container.decode(Bool.self, forKey: .isImmersed)
        mode = try container.decode(PresentationMode.self, forKey: .mode)
        isOrbitViewEnabled = try container.decode(Bool.self, forKey: .isOrbitViewEnabled)
        orbit = try container.decodeIfPresent(OrbitTarget.self, forKey: .orbit)
        collapsedSpatialCards = try container.decode(Set<String>.self, forKey: .collapsedSpatialCards)
        dashboard = try container.decode(DashboardPresentationState.self, forKey: .dashboard)
        dashboardOrder = try container.decode(DashboardBoardState.self, forKey: .dashboardOrder)
        links = try container.decodeIfPresent([CardLink].self, forKey: .links) ?? []
        roomCardOffsets = try container.decodeIfPresent([String: SIMD3<Float>].self,
                                                        forKey: .roomCardOffsets) ?? [:]
    }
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
