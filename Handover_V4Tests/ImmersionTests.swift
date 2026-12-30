@testable import Handover_V4
import Foundation
import Testing

struct ImmersionTests {
    private func enteringAlone() -> AppModel {
        let model = AppModel()
        model.toggleImmersion()
        model.immersiveSpaceState = .inTransition
        return model
    }

    private func followingPartner() -> AppModel {
        let model = AppModel()
        model.apply(SharedHandoverSnapshot(isImmersed: true))
        model.immersiveSpaceState = .inTransition
        return model
    }

    private func followingPartnerWhoMovedThings() -> AppModel {
        let model = AppModel()
        model.apply(SharedHandoverSnapshot(isImmersed: true, mode: .spatial,
                                           roomCardOffsets: [ClinicalCard.plan.rawValue: [0.3, 0, 0]],
                                           roomDashboardOffset: [0.4, 0, 0]))
        model.immersiveSpaceState = .inTransition
        return model
    }

    @Test func aFailedEntryStartedHereStopsSharingImmersion() {
        let model = enteringAlone()
        #expect(model.currentSnapshot.isImmersed)
        model.immersiveSpaceDidFailToOpen()
        #expect(!model.wantsImmersion && !model.currentSnapshot.isImmersed)
        #expect(model.immersiveSpaceState == .closed && !model.failedToFollowPartner)
    }

    @Test func anEntryThatFailsAfterAPartnersExitDoesNotReplaceTheExit() {
        let model = enteringAlone()
        model.apply(SharedHandoverSnapshot(isImmersed: false))
        let exit = model.currentSnapshot
        model.immersiveSpaceDidFailToOpen()
        #expect(!model.hasFailedEntry && model.currentSnapshot == exit)
    }

    @Test func aFailedFollowSendsNothingToThePartnerInTheICU() {
        let start = Date(timeIntervalSinceReferenceDate: 1_000)
        let partner = AppModel()
        partner.toggleImmersion()
        partner.immersiveSpaceState = .open
        partner.moveRoomDashboard(to: [0.4, 0, 0])
        var partnerReplica = SharedHandoverReplica()
        partnerReplica.begin(participant: UUID(), joinedAt: start, snapshot: SharedHandoverSnapshot())
        let follower = AppModel()
        var followerReplica = SharedHandoverReplica()
        followerReplica.begin(participant: UUID(), joinedAt: start.addingTimeInterval(5),
                              snapshot: follower.currentSnapshot)

        let entry = partnerReplica.localChange(partner.currentSnapshot)
        if let entry, let snapshot = followerReplica.receive(entry) { follower.apply(snapshot) }
        #expect(follower.wantsImmersion)
        follower.immersiveSpaceState = .inTransition
        follower.immersiveSpaceDidFailToOpen()

        #expect(follower.immersiveSpaceState == .closed && follower.failedToFollowPartner)
        #expect(followerReplica.localChange(follower.currentSnapshot) == nil)
        #expect(follower.currentSnapshot.roomDashboardOffset == [0.4, 0, 0])
    }

    @Test func aRetryAfterAFailedFollowStillLeavesThePartnerImmersed() {
        let model = followingPartner()
        model.immersiveSpaceDidFailToOpen()
        model.toggleImmersion()
        #expect(model.wantsImmersion && !model.failedToFollowPartner)
        model.immersiveSpaceState = .inTransition
        model.immersiveSpaceDidFailToOpen()
        #expect(model.currentSnapshot.isImmersed && model.failedToFollowPartner)
    }

    @Test func aPartnerWhoLeavesAndReturnsIsFollowedAgain() {
        let model = followingPartner()
        model.immersiveSpaceDidFailToOpen()
        model.apply(SharedHandoverSnapshot(isImmersed: false))
        #expect(!model.wantsImmersion && !model.failedToFollowPartner)
        model.apply(SharedHandoverSnapshot(isImmersed: true))
        #expect(model.wantsImmersion && !model.failedToFollowPartner)
    }

    @Test func anotherSharedChangeDoesNotRetryAFailedFollow() {
        let model = followingPartner()
        model.immersiveSpaceDidFailToOpen()
        model.apply(SharedHandoverSnapshot(isImmersed: true, mode: .spatial))
        #expect(model.failedToFollowPartner)
    }

    @Test func aLaterEntryStartedHereNoLongerCountsAsFollowing() {
        let model = followingPartner()
        model.immersiveSpaceState = .open
        model.immersiveSpaceDidClose()
        model.toggleImmersion()
        model.immersiveSpaceState = .inTransition
        model.immersiveSpaceDidFailToOpen()
        #expect(!model.currentSnapshot.isImmersed)
    }

    @Test func endingSharePlayAfterAFailedFollowLeavesNoImmersionRequest() {
        let model = followingPartner()
        model.immersiveSpaceDidFailToOpen()
        model.sharePlayDidEnd()
        #expect(!model.wantsImmersion && !model.failedToFollowPartner)
    }

    @Test func endingSharePlayDuringEntryMakesAFailureLocal() {
        let model = followingPartner()
        model.sharePlayDidEnd()
        model.immersiveSpaceDidFailToOpen()
        #expect(!model.wantsImmersion && !model.failedToFollowPartner)
    }

    @Test func endingSharePlayAfterAFailedFollowDropsThePartnersLayout() {
        let model = followingPartnerWhoMovedThings()
        model.immersiveSpaceDidFailToOpen()
        #expect(!model.currentSnapshot.roomCardOffsets.isEmpty)
        model.endCurrentSession()
        #expect(model.currentSnapshot.roomCardOffsets.isEmpty)
        #expect(model.currentSnapshot.roomDashboardOffset == .zero)
    }

    @Test func anEntryThatFailsAfterSharePlayEndedDropsThePartnersLayout() {
        let model = followingPartnerWhoMovedThings()
        model.endCurrentSession()
        #expect(!model.currentSnapshot.roomCardOffsets.isEmpty)
        model.immersiveSpaceDidFailToOpen()
        #expect(model.currentSnapshot.roomCardOffsets.isEmpty)
        #expect(model.currentSnapshot.roomDashboardOffset == .zero)
    }

    @Test func endingSharePlayInsideTheICUKeepsTheLayout() {
        let model = followingPartnerWhoMovedThings()
        model.immersiveSpaceState = .open
        model.endCurrentSession()
        #expect(model.wantsImmersion)
        #expect(!model.currentSnapshot.roomCardOffsets.isEmpty)
        #expect(model.currentSnapshot.roomDashboardOffset == [0.4, 0, 0])
    }

    @Test func leavingTheICUEndsImmersionForBoth() {
        let model = followingPartner()
        model.immersiveSpaceState = .open
        model.toggleImmersion()
        #expect(!model.currentSnapshot.isImmersed)
    }
}
