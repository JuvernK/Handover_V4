import Foundation
@testable import Handover_V4
import Testing

struct SharePlayExitTests {
    private let start = Date(timeIntervalSinceReferenceDate: 1_000)

    private func pairInTheICU(leaverJoinedFirst: Bool) throws -> (leaver: SharePlayDevice, partner: SharePlayDevice) {
        var leaver = SharePlayDevice.inTheICU()
        var partner = SharePlayDevice()
        leaver.join(at: start)
        partner.join(at: start.addingTimeInterval(leaverJoinedFirst ? 60 : -60))
        try SharePlayDevice.meet(&leaver, &partner, insideHearsFirst: true)
        partner.model.immersiveSpaceState = .open
        return (leaver, partner)
    }

    private func moves(_ count: Int, by device: inout SharePlayDevice) -> [SharedHandoverMessage] {
        var messages: [SharedHandoverMessage] = []
        for step in 1...count {
            device.model.moveRoomCard(ClinicalCard.plan.rawValue, to: [Float(step), 0, 0])
            let message = device.publish()
            if let message { messages.append(message) }
        }
        return messages
    }

    private func leave(_ device: inout SharePlayDevice) throws -> SharedHandoverMessage {
        device.model.toggleImmersion()
        let message = device.publish()
        return try #require(message)
    }

    private func closeRoom(_ device: inout SharePlayDevice) -> SharedHandoverMessage? {
        device.model.immersiveSpaceDidClose()
        return device.publish()
    }

    @Test(arguments: [true, false], [1, 3])
    func anExitSurvivesChangesThePartnerMakesMeanwhile(leaverJoinedFirst: Bool, moveCount: Int) throws {
        var (leaver, partner) = try pairInTheICU(leaverJoinedFirst: leaverJoinedFirst)
        let sentMoves = moves(moveCount, by: &partner)
        #expect(sentMoves.count == moveCount)
        let sentExit = try leave(&leaver)
        for move in sentMoves { _ = leaver.receive(move, from: partner.participant) }
        _ = partner.receive(sentExit, from: leaver.participant)
        #expect(!leaver.model.wantsImmersion && !partner.model.wantsImmersion)
        #expect(leaver.replica.shared == partner.replica.shared)
    }

    @Test(arguments: [true, false])
    func bothRoomsAreResetAfterAnExitDuringAChange(leaverJoinedFirst: Bool) throws {
        var (leaver, partner) = try pairInTheICU(leaverJoinedFirst: leaverJoinedFirst)
        let sentMoves = moves(3, by: &partner)
        let sentExit = try leave(&leaver)
        let leaverReset = closeRoom(&leaver)
        for move in sentMoves { _ = leaver.receive(move, from: partner.participant) }
        _ = partner.receive(sentExit, from: leaver.participant)
        if let leaverReset { _ = partner.receive(leaverReset, from: leaver.participant) }
        let partnerReset = closeRoom(&partner)
        _ = leaver.receive(try #require(partnerReset), from: partner.participant)
        #expect(leaver.replica.shared == partner.replica.shared)
        #expect(leaver.model.roomCardOffsets.isEmpty && partner.model.roomCardOffsets.isEmpty)
        #expect(leaver.model.roomDashboardOffset == .zero && partner.model.roomDashboardOffset == .zero)
        #expect(!leaver.model.wantsImmersion && !partner.model.wantsImmersion)
    }

    @Test(arguments: [true, false], [true, false])
    func anExitDuringADisconnectSurvivesThePartnersChanges(leaverJoinedFirst: Bool, leaverHearsFirst: Bool) throws {
        var (leaver, partner) = try pairInTheICU(leaverJoinedFirst: leaverJoinedFirst)
        _ = moves(3, by: &partner)
        _ = try leave(&leaver)
        try SharePlayDevice.meet(&leaver, &partner, insideHearsFirst: leaverHearsFirst)
        #expect(!leaver.model.wantsImmersion && !partner.model.wantsImmersion)
        #expect(leaver.replica.shared == partner.replica.shared)
    }

    @Test func enteringAgainAfterAnExitBringsThePartnerBack() throws {
        var (leaver, partner) = try pairInTheICU(leaverJoinedFirst: false)
        let sentExit = try leave(&leaver)
        _ = partner.receive(sentExit, from: leaver.participant)
        leaver.model.immersiveSpaceDidClose()
        partner.model.immersiveSpaceDidClose()
        leaver.model.toggleImmersion()
        let entry = leaver.publish()
        _ = partner.receive(try #require(entry), from: leaver.participant)
        #expect(leaver.model.wantsImmersion && partner.model.wantsImmersion)
    }

    @Test func aPersonInTheICUWithManyChangesStaysWhenANewcomersEntryFailed() throws {
        var inside = SharePlayDevice.inTheICU()
        var newcomer = SharePlayDevice()
        inside.join(at: start)
        _ = moves(5, by: &inside)
        newcomer.join(at: start.addingTimeInterval(60))
        newcomer.model.toggleImmersion()
        _ = newcomer.publish()
        newcomer.model.immersiveSpaceDidFailToOpen()
        _ = newcomer.publish()
        try SharePlayDevice.meet(&inside, &newcomer, insideHearsFirst: false)
        #expect(inside.model.wantsImmersion && newcomer.model.wantsImmersion)
        #expect(inside.replica.shared == newcomer.replica.shared)
        #expect(newcomer.model.roomCardOffsets == inside.model.roomCardOffsets)
    }

    @Test(arguments: [true, false], [0, 2])
    func aFailedEntryLeavesAPartnerWhoAlsoEnteredInTheICU(failingJoinedFirst: Bool, moveCount: Int) throws {
        var inside = SharePlayDevice()
        var failing = SharePlayDevice()
        inside.join(at: start)
        failing.join(at: start.addingTimeInterval(failingJoinedFirst ? -60 : 60))
        try SharePlayDevice.meet(&inside, &failing, insideHearsFirst: true)
        inside.model.toggleImmersion()
        _ = inside.publish()
        inside.model.immersiveSpaceState = .open
        if moveCount > 0 { _ = moves(moveCount, by: &inside) }
        failing.model.toggleImmersion()
        _ = failing.publish()
        failing.model.immersiveSpaceState = .inTransition
        failing.model.immersiveSpaceDidFailToOpen()
        _ = failing.publish()
        try SharePlayDevice.meet(&inside, &failing, insideHearsFirst: true)
        #expect(inside.model.wantsImmersion && failing.model.wantsImmersion)
        #expect(inside.replica.shared == failing.replica.shared)
        #expect(failing.model.roomCardOffsets == inside.model.roomCardOffsets)
        failing.model.immersiveSpaceState = .inTransition
        failing.model.immersiveSpaceDidFailToOpen()
        #expect(failing.publish() == nil && failing.model.failedToFollowPartner)
    }

    @Test func aFailedEntryLeavesAPartnerWhoFollowedInTheICU() throws {
        var failing = SharePlayDevice()
        var follower = SharePlayDevice()
        failing.join(at: start)
        follower.join(at: start.addingTimeInterval(60))
        try SharePlayDevice.meet(&failing, &follower, insideHearsFirst: true)
        failing.model.toggleImmersion()
        failing.model.immersiveSpaceState = .inTransition
        let entry = failing.publish()
        _ = follower.receive(try #require(entry), from: failing.participant)
        follower.model.immersiveSpaceState = .open
        failing.model.immersiveSpaceDidFailToOpen()
        let failure = failing.publish()
        let reply = follower.receive(try #require(failure), from: failing.participant)
        _ = failing.receive(try #require(reply), from: follower.participant)
        #expect(follower.model.wantsImmersion && failing.model.wantsImmersion)
        #expect(failing.model.followsPartnerImmersion && !failing.model.hasFailedEntry)
        let exit = try leave(&follower)
        _ = failing.receive(exit, from: follower.participant)
        #expect(!follower.model.wantsImmersion && !failing.model.wantsImmersion)
    }

    @Test func aFailedEntryStillBringsAWaitingPartnerBackToTheLauncher() throws {
        var failing = SharePlayDevice()
        var waiting = SharePlayDevice()
        failing.join(at: start)
        waiting.join(at: start.addingTimeInterval(60))
        try SharePlayDevice.meet(&failing, &waiting, insideHearsFirst: true)
        failing.model.toggleImmersion()
        let entry = failing.publish()
        _ = waiting.receive(try #require(entry), from: failing.participant)
        failing.model.immersiveSpaceDidFailToOpen()
        let failure = failing.publish()
        _ = waiting.receive(try #require(failure), from: failing.participant)
        #expect(!waiting.model.wantsImmersion && !failing.model.wantsImmersion)
    }

    @Test func aMessageWithoutAnImmersionVersionStillCarriesAnExit() throws {
        var (leaver, partner) = try pairInTheICU(leaverJoinedFirst: true)
        var sentExit = try leave(&leaver)
        sentExit.immersionVersion = nil
        _ = partner.receive(sentExit, from: leaver.participant)
        #expect(!partner.model.wantsImmersion)
    }
}
