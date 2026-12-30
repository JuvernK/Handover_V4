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

    @Test func aMessageWithoutAnImmersionVersionStillCarriesAnExit() throws {
        var (leaver, partner) = try pairInTheICU(leaverJoinedFirst: true)
        var sentExit = try leave(&leaver)
        sentExit.immersionVersion = nil
        _ = partner.receive(sentExit, from: leaver.participant)
        #expect(!partner.model.wantsImmersion)
    }
}
