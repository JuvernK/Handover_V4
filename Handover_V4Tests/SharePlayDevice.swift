import Foundation
@testable import Handover_V4
import Testing

@MainActor
struct SharePlayDevice {
    let model = AppModel()
    let participant = UUID()
    var replica = SharedHandoverReplica()

    static func inTheICU() -> Self {
        let device = Self()
        device.model.toggleImmersion()
        device.model.immersiveSpaceState = .open
        device.model.presentationMode = .spatial
        device.model.moveRoomCard(ClinicalCard.plan.rawValue, to: [0.3, 0, 0])
        device.model.moveRoomDashboard(to: [0.4, 0, 0])
        return device
    }

    static func meet(_ inside: inout Self, _ outside: inout Self, insideHearsFirst: Bool) throws {
        let insideState = try #require(inside.replica.catchUp)
        let outsideState = try #require(outside.replica.catchUp)
        if !insideHearsFirst { _ = outside.receive(insideState, from: inside.participant) }
        if let reply = inside.receive(outsideState, from: outside.participant) {
            _ = outside.receive(reply, from: inside.participant)
        }
        if insideHearsFirst { _ = outside.receive(insideState, from: inside.participant) }
    }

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
