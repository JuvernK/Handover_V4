import Foundation
@testable import Handover_V4
import Testing

struct SharePlayRestartTests {
    private let start = Date(timeIntervalSinceReferenceDate: 1_000)
    private let planOffset: [String: SIMD3<Float>] = [ClinicalCard.plan.rawValue: [0.3, 0, 0]]

    private func deviceAfterAFailedFollow() -> SharePlayDevice {
        let device = SharePlayDevice()
        device.model.apply(SharedHandoverSnapshot(isImmersed: true))
        device.model.immersiveSpaceState = .inTransition
        device.model.immersiveSpaceDidFailToOpen()
        return device
    }

    private func expectTogether(_ inside: SharePlayDevice, _ outside: SharePlayDevice) {
        #expect(inside.model.wantsImmersion && inside.model.immersiveSpaceState == .open)
        #expect(outside.model.wantsImmersion)
        #expect(inside.replica.shared == outside.replica.shared)
        #expect(outside.model.currentSnapshot.roomCardOffsets == planOffset)
        #expect(outside.model.currentSnapshot.roomDashboardOffset == [0.4, 0, 0])
    }

    @Test(arguments: [-60.0, 60.0], [true, false])
    func aRestartedSessionBringsThePartnerIn(outsideJoinOffset: TimeInterval, insideHearsFirst: Bool) throws {
        var inside = SharePlayDevice.inTheICU()
        var outside = deviceAfterAFailedFollow()
        outside.model.sharePlayDidEnd()
        inside.join(at: start)
        outside.join(at: start.addingTimeInterval(outsideJoinOffset))
        try SharePlayDevice.meet(&inside, &outside, insideHearsFirst: insideHearsFirst)
        expectTogether(inside, outside)
        #expect(!outside.model.failedToFollowPartner)
    }

    @Test(arguments: [true, false])
    func aFailedEntryBeforeThePartnerJoinsDoesNotPullThemOut(insideHearsFirst: Bool) throws {
        var inside = SharePlayDevice.inTheICU()
        var outside = SharePlayDevice()
        outside.join(at: start)
        outside.model.toggleImmersion()
        _ = outside.publish()
        outside.model.immersiveSpaceDidFailToOpen()
        _ = outside.publish()
        inside.join(at: start.addingTimeInterval(60))
        try SharePlayDevice.meet(&inside, &outside, insideHearsFirst: insideHearsFirst)
        expectTogether(inside, outside)
    }

    @Test(arguments: [-60.0, 60.0], [true, false])
    func anEntryThatFailsAfterMeetingDoesNotPullThePartnerOut(outsideJoinOffset: TimeInterval,
                                                              insideHearsFirst: Bool) throws {
        var inside = SharePlayDevice.inTheICU()
        var outside = SharePlayDevice()
        outside.model.toggleImmersion()
        outside.model.immersiveSpaceState = .inTransition
        inside.join(at: start)
        outside.join(at: start.addingTimeInterval(outsideJoinOffset))
        try SharePlayDevice.meet(&inside, &outside, insideHearsFirst: insideHearsFirst)
        outside.model.immersiveSpaceDidFailToOpen()
        #expect(outside.publish() == nil)
        #expect(outside.model.failedToFollowPartner)
        #expect(inside.model.wantsImmersion && outside.model.wantsImmersion)
        #expect(inside.replica.shared == outside.replica.shared)
    }

    @Test func aRetryAfterTheRestartEndsInTheSameRoom() throws {
        var inside = SharePlayDevice.inTheICU()
        var outside = deviceAfterAFailedFollow()
        outside.model.sharePlayDidEnd()
        outside.join(at: start)
        inside.join(at: start.addingTimeInterval(60))
        try SharePlayDevice.meet(&inside, &outside, insideHearsFirst: true)
        outside.model.immersiveSpaceState = .inTransition
        outside.model.immersiveSpaceDidFailToOpen()
        #expect(outside.publish() == nil)
        outside.model.toggleImmersion()
        outside.model.immersiveSpaceState = .open
        #expect(outside.publish() == nil)
        expectTogether(inside, outside)
    }

    @Test(arguments: [true, false])
    func leavingTheICUAfterMeetingStillTakesBothOut(insidePersonLeaves: Bool) throws {
        var inside = SharePlayDevice.inTheICU()
        var outside = SharePlayDevice()
        outside.join(at: start)
        inside.join(at: start.addingTimeInterval(60))
        try SharePlayDevice.meet(&inside, &outside, insideHearsFirst: true)
        outside.model.immersiveSpaceState = .open
        if insidePersonLeaves {
            inside.model.toggleImmersion()
            let exit = inside.publish()
            _ = outside.receive(try #require(exit), from: inside.participant)
        } else {
            outside.model.toggleImmersion()
            let exit = outside.publish()
            _ = inside.receive(try #require(exit), from: outside.participant)
        }
        #expect(!inside.model.wantsImmersion && !outside.model.wantsImmersion)
    }

    @Test(arguments: [true, false], [true, false])
    func leavingTheICUDuringABriefDisconnectStillTakesBothOut(insidePersonLeaves: Bool,
                                                              insideHearsFirst: Bool) throws {
        var inside = SharePlayDevice.inTheICU()
        var outside = SharePlayDevice()
        outside.join(at: start)
        inside.join(at: start.addingTimeInterval(60))
        try SharePlayDevice.meet(&inside, &outside, insideHearsFirst: true)
        outside.model.immersiveSpaceState = .open
        if insidePersonLeaves {
            inside.model.toggleImmersion()
            let exit = inside.publish()
            #expect(exit != nil)
        } else {
            outside.model.toggleImmersion()
            let exit = outside.publish()
            #expect(exit != nil)
        }
        try SharePlayDevice.meet(&inside, &outside, insideHearsFirst: insideHearsFirst)
        #expect(!inside.model.wantsImmersion && !outside.model.wantsImmersion)
        #expect(inside.replica.shared == outside.replica.shared)
    }

    @Test func twoPeopleAtTheLauncherStayThere() throws {
        var first = SharePlayDevice()
        var second = SharePlayDevice()
        first.join(at: start)
        second.join(at: start.addingTimeInterval(60))
        try SharePlayDevice.meet(&first, &second, insideHearsFirst: true)
        #expect(!first.model.wantsImmersion && !second.model.wantsImmersion)
    }
}
