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

    private func publish(_ snapshot: SharedHandoverSnapshot,
                         from replica: inout SharedHandoverReplica) throws -> SharedHandoverMessage {
        let message = replica.localChange(snapshot)
        return try #require(message)
    }

    private func receive(_ message: SharedHandoverMessage,
                         at replica: inout SharedHandoverReplica) throws -> SharedHandoverSnapshot {
        let snapshot = replica.receive(message)
        return try #require(snapshot)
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
        "dashboard":{"expandedSections":["assessment"],"focusedSection":"assessment","collapsedConcerns":["sys-resp"]},
        "dashboardOrder":{"order":["recommendation","situation","background","assessment"]}},
        "version":{"count":3,"joinedAt":1000,"participant":"6F9619FF-8B86-D011-B42D-00C04FC964FF"}}
        """
        let message = try JSONDecoder().decode(SharedHandoverMessage.self, from: Data(json.utf8))
        #expect(message.snapshot.mode == .spatial && message.snapshot.isOrbitViewEnabled)
        #expect(message.snapshot.orbit == OrbitTarget(card: .vitals, isExpanded: true))
        #expect(message.snapshot.collapsedSpatialCards == ["Labs"])
        #expect(message.snapshot.dashboard.expandedSections == [.assessment])
        #expect(message.snapshot.dashboard.collapsedConcerns == ["sys-resp"])
        #expect(message.snapshot.dashboardOrder.order.first == .recommendation)
        #expect(message.version.count == 3 && message.version.joinedAt == early)
        #expect(message.snapshot.links.isEmpty && message.snapshot.roomCardOffsets.isEmpty)
        #expect(message.snapshot.roomDashboardOffset == .zero)
        #expect(message.snapshot.linkSources.isEmpty && message.snapshot.linkCreations.isEmpty)
    }

    @Test func aFamilyOrbitTargetReachesTheOtherDevice() throws {
        var sender = replica(alice, joinedAt: early)
        var receiver = replica(bob, joinedAt: early.addingTimeInterval(5))
        let target = OrbitTarget(card: .family, isExpanded: true)
        let snapshot = SharedHandoverSnapshot(mode: .spatial, isOrbitViewEnabled: true, orbit: target,
                                              collapsedSpatialCards: [ClinicalCard.family.rawValue])
        let wire = try JSONEncoder().encode(publish(snapshot, from: &sender))
        let viewer = AppModel()
        viewer.apply(try receive(JSONDecoder().decode(SharedHandoverMessage.self, from: wire), at: &receiver))
        #expect(viewer.orbit.state.target == target)
        viewer.isOrbitViewEnabled = false
        #expect(!viewer.isCardExpanded(ClinicalCard.family.rawValue))
    }

    @Test func linksTravelWithTheSnapshotAndUnknownFieldsAreIgnored() throws {
        let json = """
        {"isImmersed":true,"mode":"spatial","isOrbitViewEnabled":false,
        "collapsedSpatialCards":[],"dashboard":{"expandedSections":[],"collapsedConcerns":[]},
        "dashboardOrder":{"order":["situation","background","assessment","recommendation"]},
        "links":[{"source":"p1-vital-5","target":"p1-lab-3"}],"roomCardOffsets":{"Plan":[0.25,0,-0.5]},
        "roomDashboardOffset":[0.4,0.1,-0.3],"addedByALaterBuild":1}
        """
        let snapshot = try JSONDecoder().decode(SharedHandoverSnapshot.self, from: Data(json.utf8))
        #expect(snapshot.links == [CardLink(source: "p1-vital-5", target: "p1-lab-3")])
        #expect(snapshot.roomCardOffsets == ["Plan": [0.25, 0, -0.5]])
        #expect(snapshot.roomDashboardOffset == [0.4, 0.1, -0.3])
        let roundTrip = try JSONDecoder().decode(SharedHandoverSnapshot.self, from: JSONEncoder().encode(snapshot))
        #expect(roundTrip == snapshot)
    }

    @Test func aMovedDashboardReachesTheOtherDeviceAndALateJoiner() throws {
        var moved = SharedHandoverSnapshot(isImmersed: true)
        moved.roomDashboardOffset = [0.4, 0.1, -0.3]
        var mover = replica(alice, joinedAt: early)
        var partner = replica(bob, joinedAt: early.addingTimeInterval(5))
        var joiner = replica(UUID(), joinedAt: early.addingTimeInterval(9))
        let seenByPartner = try receive(try publish(moved, from: &mover), at: &partner)
        let seenByJoiner = try receive(try #require(mover.catchUp), at: &joiner)
        #expect(seenByPartner.roomDashboardOffset == [0.4, 0.1, -0.3])
        #expect(seenByJoiner.roomDashboardOffset == [0.4, 0.1, -0.3])
    }

    @Test func aLinkReachesTheOtherDeviceAndALateJoiner() throws {
        let link = CardLink(source: "p1-lab-3", target: "p1-plan-2")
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

    @Test func aPeerSeesTheStartThenTheArrowThenTheRestoredStart() throws {
        let start = "p1-lab-3"
        let author = AppModel()
        author.presentationMode = .spatial
        author.useLinkParticipant(alice)
        author.isLinkingItems = true
        let viewer = AppModel()
        viewer.useLinkParticipant(bob)
        var authorReplica = replica(alice, joinedAt: early, showing: author.currentSnapshot)
        var viewerReplica = replica(bob, joinedAt: early.addingTimeInterval(5), showing: viewer.currentSnapshot)

        author.selectLinkItem(start)
        let selection = try publish(author.currentSnapshot, from: &authorReplica)
        viewer.apply(try receive(selection, at: &viewerReplica))
        #expect(viewer.cardLinks.isEmpty && viewer.isRemoteLinkSource(start))

        author.selectLinkItem(start)
        let cancellation = try publish(author.currentSnapshot, from: &authorReplica)
        viewer.apply(try receive(cancellation, at: &viewerReplica))
        #expect(!viewer.isRemoteLinkSource(start))
        author.selectLinkItem(start)

        author.selectLinkItem("p1-plan-2")
        let creation = try publish(author.currentSnapshot, from: &authorReplica)
        viewer.apply(try receive(creation, at: &viewerReplica))
        #expect(viewer.cardLinks.count == 1 && !viewer.isRemoteLinkSource(start))

        author.undoCardLink()
        let undo = try publish(author.currentSnapshot, from: &authorReplica)
        let decoded = try JSONDecoder().decode(SharedHandoverMessage.self, from: JSONEncoder().encode(undo))
        viewer.apply(try receive(decoded, at: &viewerReplica))
        #expect(viewer.cardLinks.isEmpty && viewer.isRemoteLinkSource(start))
        #expect(viewerReplica.receive(creation) == nil)

        let catchUp = try #require(authorReplica.catchUp)
        var joiner = replica(UUID(), joinedAt: early.addingTimeInterval(10))
        let joined = try receive(catchUp, at: &joiner)
        #expect(joined.links.isEmpty && joined.linkSources == [alice: start])
    }

    @Test(arguments: [true, false])
    func concurrentCardExpansionAndLinkUndoBothReachTheOtherDevice(authorJoinedFirst: Bool) throws {
        let link = CardLink(source: "p1-lab-3", target: "p1-plan-2")
        let initial = SharedHandoverSnapshot(mode: .spatial, collapsedSpatialCards: ["Plan"], links: [link])
        let late = early.addingTimeInterval(5)
        var author = replica(alice, joinedAt: authorJoinedFirst ? early : late, showing: initial)
        var viewer = replica(bob, joinedAt: authorJoinedFirst ? late : early, showing: initial)
        var undone = initial
        undone.links = []
        undone.linkSources = [alice: link.source]
        var expanded = initial
        expanded.collapsedSpatialCards = []
        let undo = try publish(undone, from: &author)
        let openCard = try publish(expanded, from: &viewer)
        _ = author.receive(openCard)
        _ = viewer.receive(undo)
        #expect(author.shared == viewer.shared)
        #expect(author.shared.links.isEmpty && author.shared.collapsedSpatialCards.isEmpty)
        #expect(author.shared.linkSources == [alice: link.source])
    }

    @Test func concurrentParticipantsCanEachSelectAndCreateALink() throws {
        let aliceLink = CardLink(source: "p1-lab-3", target: "p1-plan-2")
        let bobLink = CardLink(source: "p1-vital-5", target: "p1-lab-3")
        let initial = SharedHandoverSnapshot(mode: .spatial)
        var first = replica(alice, joinedAt: early, showing: initial)
        var second = replica(bob, joinedAt: early.addingTimeInterval(5), showing: initial)
        var aliceDraft = initial
        aliceDraft.linkSources = [alice: aliceLink.source]
        var bobDraft = initial
        bobDraft.linkSources = [bob: bobLink.source]
        let aliceSelection = try publish(aliceDraft, from: &first)
        let bobSelection = try publish(bobDraft, from: &second)
        _ = first.receive(bobSelection)
        _ = second.receive(aliceSelection)
        #expect(first.shared == second.shared)
        #expect(first.shared.linkSources == [alice: aliceLink.source, bob: bobLink.source])

        var aliceResult = first.shared
        aliceResult.links = [aliceLink]
        aliceResult.linkSources[alice] = nil
        var bobResult = second.shared
        bobResult.links = [bobLink]
        bobResult.linkSources[bob] = nil
        let aliceCreation = try publish(aliceResult, from: &first)
        let bobCreation = try publish(bobResult, from: &second)
        _ = first.receive(bobCreation)
        _ = second.receive(aliceCreation)
        #expect(first.shared == second.shared)
        #expect(Set(first.shared.links) == [aliceLink, bobLink] && first.shared.linkSources.isEmpty)
    }

    @Test func undoPreservesSomeoneElsesConcurrentCreationOfTheSameArrow() throws {
        let source = "p1-lab-3"
        let destination = "p1-plan-2"
        let link = CardLink(source: source, target: destination)
        let author = AppModel()
        author.presentationMode = .spatial
        author.useLinkParticipant(alice)
        author.isLinkingItems = true
        let coauthor = AppModel()
        coauthor.presentationMode = .spatial
        coauthor.useLinkParticipant(bob)
        coauthor.isLinkingItems = true
        var first = replica(alice, joinedAt: early, showing: author.currentSnapshot)
        var second = replica(bob, joinedAt: early.addingTimeInterval(5), showing: coauthor.currentSnapshot)

        author.selectLinkItem(source)
        author.selectLinkItem(destination)
        let firstCreation = try publish(author.currentSnapshot, from: &first)
        coauthor.selectLinkItem(source)
        coauthor.selectLinkItem(destination)
        let secondCreation = try publish(coauthor.currentSnapshot, from: &second)
        author.undoCardLink()
        let undo = try publish(author.currentSnapshot, from: &first)

        author.apply(try receive(secondCreation, at: &first))
        coauthor.apply(try receive(undo, at: &second))
        #expect(second.receive(firstCreation) == nil)
        #expect(first.shared == second.shared)
        #expect(author.cardLinks == [link] && author.linkSource == source)
        #expect(coauthor.cardLinks == [link] && coauthor.canUndoCardLink)
        coauthor.undoCardLink()
        #expect(coauthor.cardLinks.isEmpty && coauthor.linkSource == source)
    }
}

extension SharePlayReplicaTests {
    @Test func undoWithLinkModeOffReachesThePeerWithoutRestoringAStart() throws {
        let start = "p1-lab-3"
        let author = AppModel()
        author.presentationMode = .spatial
        author.useLinkParticipant(alice)
        author.isLinkingItems = true
        let viewer = AppModel()
        viewer.useLinkParticipant(bob)
        var authorReplica = replica(alice, joinedAt: early, showing: author.currentSnapshot)
        var viewerReplica = replica(bob, joinedAt: early.addingTimeInterval(5), showing: viewer.currentSnapshot)

        author.selectLinkItem(start)
        author.selectLinkItem("p1-plan-2")
        let creation = try publish(author.currentSnapshot, from: &authorReplica)
        viewer.apply(try receive(creation, at: &viewerReplica))
        #expect(viewer.cardLinks.count == 1)

        author.isLinkingItems = false
        author.undoCardLink()
        #expect(!author.isLinkingItems && author.linkSource == nil)
        let undo = try publish(author.currentSnapshot, from: &authorReplica)
        viewer.apply(try receive(undo, at: &viewerReplica))
        #expect(viewer.cardLinks.isEmpty && !viewer.isRemoteLinkSource(start))
        #expect(!viewer.isLinkingItems && viewer.linkSource == nil)

        let catchUp = try #require(authorReplica.catchUp)
        var joiner = replica(UUID(), joinedAt: early.addingTimeInterval(10))
        let joined = try receive(catchUp, at: &joiner)
        #expect(joined.links.isEmpty && joined.linkSources.isEmpty)
    }
}
