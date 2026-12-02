import Foundation
@testable import Handover_V4
import Testing

struct SharePlayReplicaTests {
    private let early = Date(timeIntervalSinceReferenceDate: 1_000)
    private let alice = UUID()
    private let bob = UUID()

    private func replica(_ participant: UUID, joinedAt: Date,
                         showing snapshot: SharedHandoverSnapshot = .init()) -> SharedHandoverReplica {
        var replica = SharedHandoverReplica()
        replica.begin(participant: participant, joinedAt: joinedAt, snapshot: snapshot)
        return replica
    }

    @Test func nothingIsSentOutsideASession() {
        var idle = SharedHandoverReplica()
        let outgoing = idle.localChange(SharedHandoverSnapshot(mode: .spatial, isOrbitViewEnabled: true))
        #expect(outgoing == nil)
        #expect(idle.catchUp == nil)
    }

    @Test func aChangeIsSentOnceAndNotEchoed() throws {
        var sender = replica(alice, joinedAt: early)
        var receiver = replica(bob, joinedAt: early.addingTimeInterval(5))
        let change = SharedHandoverSnapshot(isImmersed: true, mode: .spatial)
        let sent = sender.localChange(change)
        let message = try #require(sent)
        let resent = sender.localChange(change)
        #expect(resent == nil)
        let applied = receiver.receive(message)
        let echoed = receiver.localChange(change)
        let reapplied = receiver.receive(message)
        #expect(applied == change && echoed == nil && reapplied == nil)
    }

    @Test func aLateJoinerAdoptsTheGroupInsteadOfResettingIt() throws {
        var group = replica(alice, joinedAt: early, showing: SharedHandoverSnapshot(mode: .spatial))
        var joiner = replica(bob, joinedAt: early.addingTimeInterval(5))
        let joinerState = try #require(joiner.catchUp)
        let groupState = try #require(group.catchUp)
        let groupApplied = group.receive(joinerState)
        let joinerApplied = joiner.receive(groupState)
        #expect(groupApplied == nil)
        #expect(joinerApplied?.mode == .spatial)
    }

    @Test func simultaneousChangesConvergeOnOneWinner() throws {
        var first = replica(alice, joinedAt: early)
        var second = replica(bob, joinedAt: early.addingTimeInterval(5))
        let firstSent = first.localChange(SharedHandoverSnapshot(mode: .spatial, isOrbitViewEnabled: true))
        let secondSent = second.localChange(SharedHandoverSnapshot(mode: .spatial))
        let fromFirst = try #require(firstSent)
        let fromSecond = try #require(secondSent)
        _ = first.receive(fromSecond)
        _ = second.receive(fromFirst)
        #expect(first.shared == second.shared)
        #expect(first.shared.isOrbitViewEnabled)
    }

    @Test func leavingStopsBothDirections() throws {
        var sender = replica(alice, joinedAt: early)
        var leaver = replica(bob, joinedAt: early)
        let sent = sender.localChange(SharedHandoverSnapshot(mode: .spatial, isOrbitViewEnabled: true))
        let message = try #require(sent)
        leaver.end()
        let applied = leaver.receive(message)
        let outgoing = leaver.localChange(SharedHandoverSnapshot(mode: .spatial))
        #expect(applied == nil && outgoing == nil && leaver.catchUp == nil)
    }

    @Test func versionsOrderByCountThenEarlierJoiner() {
        let first = SharedHandoverVersion(count: 1, joinedAt: early, participant: alice)
        let later = SharedHandoverVersion(count: 1, joinedAt: early.addingTimeInterval(5), participant: bob)
        #expect(later < first)
        #expect(first < first.next(joinedAt: early.addingTimeInterval(5), participant: bob))
    }

    @Test func wireFormatDecodesFromALiteralMessage() throws {
        let json = """
        {"snapshot":{"isImmersed":true,"mode":"spatial","isOrbitViewEnabled":true,
        "orbit":{"card":"Vitals","isExpanded":true},
        "collapsedSpatialCards":["Labs"],
        "dashboard":{"expandedSections":["assessment"],"focusedSection":"assessment","expandedConcerns":["sys-resp"]},
        "dashboardOrder":{"order":["recommendation","situation","background","assessment"]}},
        "version":{"count":3,"joinedAt":1000,"participant":"6F9619FF-8B86-D011-B42D-00C04FC964FF"}}
        """
        let message = try JSONDecoder().decode(SharedHandoverMessage.self, from: Data(json.utf8))
        #expect(message.snapshot.mode == .spatial && message.snapshot.isOrbitViewEnabled)
        #expect(message.snapshot.orbit == OrbitTarget(card: .vitals, isExpanded: true))
        #expect(message.snapshot.collapsedSpatialCards == ["Labs"])
        #expect(message.snapshot.dashboard.expandedSections == [.assessment])
        #expect(message.snapshot.dashboard.expandedConcerns == ["sys-resp"])
        #expect(message.snapshot.dashboardOrder.order.first == .recommendation)
        #expect(message.version.count == 3 && message.version.joinedAt == early)
        #expect(message.snapshot.links.isEmpty && message.snapshot.roomCardOffsets.isEmpty)
    }

    @Test func linksTravelWithTheSnapshotAndUnknownFieldsAreIgnored() throws {
        let json = """
        {"isImmersed":true,"mode":"spatial","isOrbitViewEnabled":false,
        "collapsedSpatialCards":[],"dashboard":{"expandedSections":[],"expandedConcerns":[]},
        "dashboardOrder":{"order":["situation","background","assessment","recommendation"]},
        "links":[{"source":"p2-vital-5","target":"p2-lab-3"}],"roomCardOffsets":{"Plan":[0.25,0,-0.5]},
        "addedByALaterBuild":1}
        """
        let snapshot = try JSONDecoder().decode(SharedHandoverSnapshot.self, from: Data(json.utf8))
        #expect(snapshot.links == [CardLink(source: "p2-vital-5", target: "p2-lab-3")])
        #expect(snapshot.roomCardOffsets == ["Plan": [0.25, 0, -0.5]])
        let roundTrip = try JSONDecoder().decode(SharedHandoverSnapshot.self, from: JSONEncoder().encode(snapshot))
        #expect(roundTrip == snapshot)
    }

    @Test func aLinkReachesTheOtherDeviceAndALateJoiner() throws {
        let link = CardLink(source: "p2-lab-3", target: "p2-plan-2")
        var author = replica(alice, joinedAt: early, showing: SharedHandoverSnapshot(mode: .spatial))
        var viewer = replica(bob, joinedAt: early.addingTimeInterval(5))
        let sent = author.localChange(SharedHandoverSnapshot(mode: .spatial, links: [link]))
        let message = try #require(sent)
        let applied = viewer.receive(message)
        #expect(applied?.links == [link])

        var joiner = replica(UUID(), joinedAt: early.addingTimeInterval(10))
        let catchUp = try #require(author.catchUp)
        let joined = joiner.receive(catchUp)
        #expect(joined?.links == [link])
    }
}
