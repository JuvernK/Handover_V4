import Foundation
@preconcurrency import GroupActivities
import Combine

/// Owns one group session: its messenger and the replica that versions what is shared.
/// Not observable, so replication bookkeeping never feeds back into view observation.
@MainActor
final class SessionController {
    let session: GroupSession<SharePlayTogether>
    private let messenger: GroupSessionMessenger
    private let systemCoordinator: SystemCoordinator
    private var replica = SharedHandoverReplica()
    private var seating: ParticipantSeating?

    private weak var appModel: AppModel?

    init?(_ groupSession: GroupSession<SharePlayTogether>, appModel: AppModel) async {
        guard let groupSystemCoordinator = await groupSession.systemCoordinator else {
            return nil
        }
        session = groupSession
        messenger = GroupSessionMessenger(session: session, deliveryMode: .reliable)
        systemCoordinator = groupSystemCoordinator
        self.appModel = appModel
        appModel.useLinkParticipant(session.localParticipant.id)
        replica.begin(participant: session.localParticipant.id, joinedAt: .now, snapshot: appModel.currentSnapshot)

        observeMessages()
        observeArrivingParticipants()
        observeLocalSeat()

        systemCoordinator.configuration.supportsGroupImmersiveSpace = true
        reseatParticipantsIfSeatingChanged(for: appModel.currentSnapshot)

        session.join()
    }

    private func reseatParticipantsIfSeatingChanged(for snapshot: SharedHandoverSnapshot) {
        let seating = ParticipantSeating(snapshot)
        guard self.seating != seating else { return }
        self.seating = seating
        systemCoordinator.configuration.spatialTemplatePreference = seating.preference
    }

    /// The snapshot most recently sent or adopted in this session.
    var sharedSnapshot: SharedHandoverSnapshot { replica.shared }

    func leave() {
        session.leave()
    }

    /// Stops applying and sending snapshots once the session is invalidated.
    func end() {
        replica.end()
    }

    func publish(_ snapshot: SharedHandoverSnapshot) {
        reseatParticipantsIfSeatingChanged(for: snapshot)
        guard let message = replica.localChange(snapshot) else { return }
        send(message)
    }

    private func send(_ message: SharedHandoverMessage) {
        Task {
            do {
                try await messenger.send(message)
            } catch {
                print("❌ Failed to send SharePlay snapshot: \(error)")
            }
        }
    }

    private func observeMessages() {
        Task.immediate(name: "SharePlay snapshot observation") {
            for await (message, context) in messenger.messages(of: SharedHandoverMessage.self) {
                // Commit local actions that observation has not delivered yet before merging a peer's snapshot.
                if let appModel { publish(appModel.currentSnapshot) }
                let reception = replica.receive(message, from: context.source.id,
                                                isInsideICU: appModel?.isInsideICU == true)
                if let snapshot = reception.snapshot { appModel?.apply(snapshot) }
                if let reply = reception.reply { send(reply) }
            }
        }
    }

    private func observeLocalSeat() {
        appModel?.isSeatedBySharePlay = systemCoordinator.localParticipantState.seat != nil
        Task.immediate(name: "SharePlay seat observation") {
            for await state in systemCoordinator.localParticipantStates {
                guard replica.isActive else { return }
                appModel?.isSeatedBySharePlay = state.seat != nil
            }
        }
    }

    private func observeArrivingParticipants() {
        Task.immediate(name: "SharePlay participant observation") {
            var previous = Set<Participant>()
            for await active in session.$activeParticipants.values {
                guard replica.isActive else { return }
                appModel?.setActiveLinkParticipants(Set(active.map(\.id)))
                let remote = active.filter { $0.id != session.localParticipant.id }
                defer { previous = remote }
                replica.forget(Set(previous.subtracting(remote).map(\.id)))
                let arrived = remote.subtracting(previous)
                guard !arrived.isEmpty, let message = replica.catchUp else { continue }
                do {
                    try await messenger.send(message, to: .only(arrived))
                } catch {
                    print("❌ Failed to send SharePlay catch-up: \(error)")
                }
            }
        }
    }
}
