import Foundation
@testable import Handover_V4
import Testing

struct SharePlayRestartTests {
    private struct Device {
        let model = AppModel()
        let participant = UUID()
        var replica = SharedHandoverReplica()

        mutating func join(at date: Date) {
            model.useLinkParticipant(participant)
            replica.begin(participant: participant, joinedAt: date, snapshot: model.currentSnapshot)
        }

        mutating func publish() -> SharedHandoverMessage? {
            replica.localChange(model.currentSnapshot)
        }

        mutating func receive(_ message: SharedHandoverMessage, from sender: UUID) -> SharedHandoverMessage? {
            let reception = replica.receive(message, from: sender, isInsideICU: model.isInsideICU)
            model.adopt(reception)
            return reception.reply
        }
    }

    private let start = Date(timeIntervalSinceReferenceDate: 1_000)
    private let planOffset: [String: SIMD3<Float>] = [ClinicalCard.plan.rawValue: [0.3, 0, 0]]

    private func deviceInTheICU() -> Device {
        let device = Device()
        device.model.toggleImmersion()
        device.model.immersiveSpaceState = .open
        device.model.presentationMode = .spatial
        device.model.moveRoomCard(ClinicalCard.plan.rawValue, to: [0.3, 0, 0])
        device.model.moveRoomDashboard(to: [0.4, 0, 0])
        return device
    }

    private func deviceAfterAFailedFollow() -> Device {
        let device = Device()
        device.model.apply(SharedHandoverSnapshot(isImmersed: true))
        device.model.immersiveSpaceState = .inTransition
        device.model.immersiveSpaceDidFailToOpen()
        return device
    }

    private func meet(_ inside: inout Device, _ outside: inout Device, insideHearsFirst: Bool) throws {
        let insideState = try #require(inside.replica.catchUp)
        let outsideState = try #require(outside.replica.catchUp)
        if !insideHearsFirst { _ = outside.receive(insideState, from: inside.participant) }
        if let reply = inside.receive(outsideState, from: outside.participant) {
            _ = outside.receive(reply, from: inside.participant)
        }
        if insideHearsFirst { _ = outside.receive(insideState, from: inside.participant) }
    }

    private func expectTogether(_ inside: Device, _ outside: Device) {
        #expect(inside.model.wantsImmersion && inside.model.immersiveSpaceState == .open)
        #expect(outside.model.wantsImmersion)
        #expect(inside.replica.shared == outside.replica.shared)
        #expect(outside.model.currentSnapshot.roomCardOffsets == planOffset)
        #expect(outside.model.currentSnapshot.roomDashboardOffset == [0.4, 0, 0])
    }

    @Test(arguments: [-60.0, 60.0], [true, false])
    func aRestartedSessionBringsThePartnerIn(outsideJoinOffset: TimeInterval, insideHearsFirst: Bool) throws {
        var inside = deviceInTheICU()
        var outside = deviceAfterAFailedFollow()
        outside.model.sharePlayDidEnd()
        inside.join(at: start)
        outside.join(at: start.addingTimeInterval(outsideJoinOffset))
        try meet(&inside, &outside, insideHearsFirst: insideHearsFirst)
        expectTogether(inside, outside)
        #expect(!outside.model.failedToFollowPartner)
    }

    @Test(arguments: [true, false])
    func aFailedEntryBeforeThePartnerJoinsDoesNotPullThemOut(insideHearsFirst: Bool) throws {
        var inside = deviceInTheICU()
        var outside = Device()
        outside.join(at: start)
        outside.model.toggleImmersion()
        _ = outside.publish()
        outside.model.immersiveSpaceDidFailToOpen()
        _ = outside.publish()
        inside.join(at: start.addingTimeInterval(60))
        try meet(&inside, &outside, insideHearsFirst: insideHearsFirst)
        expectTogether(inside, outside)
    }

    @Test(arguments: [-60.0, 60.0], [true, false])
    func anEntryThatFailsAfterMeetingDoesNotPullThePartnerOut(outsideJoinOffset: TimeInterval,
                                                              insideHearsFirst: Bool) throws {
        var inside = deviceInTheICU()
        var outside = Device()
        outside.model.toggleImmersion()
        outside.model.immersiveSpaceState = .inTransition
        inside.join(at: start)
        outside.join(at: start.addingTimeInterval(outsideJoinOffset))
        try meet(&inside, &outside, insideHearsFirst: insideHearsFirst)
        outside.model.immersiveSpaceDidFailToOpen()
        #expect(outside.publish() == nil)
        #expect(outside.model.failedToFollowPartner)
        #expect(inside.model.wantsImmersion && outside.model.wantsImmersion)
        #expect(inside.replica.shared == outside.replica.shared)
    }

    @Test func aRetryAfterTheRestartEndsInTheSameRoom() throws {
        var inside = deviceInTheICU()
        var outside = deviceAfterAFailedFollow()
        outside.model.sharePlayDidEnd()
        outside.join(at: start)
        inside.join(at: start.addingTimeInterval(60))
        try meet(&inside, &outside, insideHearsFirst: true)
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
        var inside = deviceInTheICU()
        var outside = Device()
        outside.join(at: start)
        inside.join(at: start.addingTimeInterval(60))
        try meet(&inside, &outside, insideHearsFirst: true)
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
        var inside = deviceInTheICU()
        var outside = Device()
        outside.join(at: start)
        inside.join(at: start.addingTimeInterval(60))
        try meet(&inside, &outside, insideHearsFirst: true)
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
        try meet(&inside, &outside, insideHearsFirst: insideHearsFirst)
        #expect(!inside.model.wantsImmersion && !outside.model.wantsImmersion)
        #expect(inside.replica.shared == outside.replica.shared)
    }

    @Test func twoPeopleAtTheLauncherStayThere() throws {
        var first = Device()
        var second = Device()
        first.join(at: start)
        second.join(at: start.addingTimeInterval(60))
        try meet(&first, &second, insideHearsFirst: true)
        #expect(!first.model.wantsImmersion && !second.model.wantsImmersion)
    }
}
