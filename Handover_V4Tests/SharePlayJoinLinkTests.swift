import Foundation
@testable import Handover_V4
import Testing

/// Links already on a device when it joins a session.
struct SharePlayJoinLinkTests {
    private struct Device {
        let model: AppModel
        var replica = SharedHandoverReplica()

        func draw(_ link: CardLink) {
            model.isLinkingItems = true
            model.selectLinkItem(link.source)
            model.selectLinkItem(link.target)
            model.isLinkingItems = false
        }

        mutating func join(as participant: UUID, at date: Date) {
            model.useLinkParticipant(participant)
            replica.begin(participant: participant, joinedAt: date, snapshot: model.currentSnapshot)
        }

        mutating func publish() throws -> SharedHandoverMessage {
            let message = replica.localChange(model.currentSnapshot)
            return try #require(message)
        }

        mutating func receive(_ message: SharedHandoverMessage) {
            if let snapshot = replica.receive(message) {
                model.apply(snapshot)
            }
        }
    }

    private let early = Date(timeIntervalSinceReferenceDate: 1_000)
    private let alice = UUID()
    private let bob = UUID()
    private let link = CardLink(source: "p2-lab-3", target: "p2-plan-2")
    private let otherLink = CardLink(source: "p2-vital-5", target: "p2-lab-3")

    private func device() -> Device {
        let model = AppModel()
        model.presentationMode = .spatial
        return Device(model: model)
    }

    @Test(arguments: [true, false])
    func anEarlierLinkSurvivesTheJoinersCardChange(changesBeforeCatchUp: Bool) throws {
        var host = device()
        var guest = device()
        host.draw(link)
        host.join(as: alice, at: early)
        guest.join(as: bob, at: early.addingTimeInterval(60))
        let hostState = try #require(host.replica.catchUp)

        if !changesBeforeCatchUp { guest.receive(hostState) }
        guest.model.toggleRoomCard(.labs)
        host.receive(try guest.publish())
        if changesBeforeCatchUp { guest.receive(hostState) }

        #expect(host.replica.shared == guest.replica.shared)
        #expect(host.model.cardLinks == [link] && guest.model.cardLinks == [link])
        #expect(host.replica.shared.collapsedSpatialCards == [ClinicalCard.labs.rawValue])
    }

    @Test(arguments: [-60.0, 60.0])
    func linksFromBothDevicesAreKept(guestJoinOffset: TimeInterval) throws {
        var host = device()
        var guest = device()
        host.draw(link)
        guest.draw(otherLink)
        host.join(as: alice, at: early)
        guest.join(as: bob, at: early.addingTimeInterval(guestJoinOffset))
        let hostState = try #require(host.replica.catchUp)
        let guestState = try #require(guest.replica.catchUp)

        host.receive(guestState)
        guest.receive(hostState)

        #expect(host.replica.shared == guest.replica.shared)
        #expect(Set(host.model.cardLinks) == [link, otherLink])
        #expect(Set(guest.model.cardLinks) == [link, otherLink])
    }

    @Test func aRejoiningDeviceCannotReviveALinkClearedInTheSession() throws {
        var host = device()
        var guest = device()
        host.draw(link)
        host.join(as: alice, at: early)
        guest.join(as: bob, at: early.addingTimeInterval(60))
        guest.receive(try #require(host.replica.catchUp))
        #expect(guest.model.cardLinks == [link])

        guest.replica.end()
        host.model.clearCardLinks()
        _ = try host.publish()
        guest.join(as: UUID(), at: early.addingTimeInterval(120))
        let staleState = try #require(guest.replica.catchUp)
        guest.receive(try #require(host.replica.catchUp))
        host.receive(staleState)

        #expect(host.replica.shared == guest.replica.shared)
        #expect(host.model.cardLinks.isEmpty && guest.model.cardLinks.isEmpty)
    }
}
