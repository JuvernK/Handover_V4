import Foundation
@preconcurrency import GroupActivities
import Observation
import Combine

@Observable
@MainActor
final class SessionController {
    let session: GroupSession<SharePlayTogether>
    private let messenger: GroupSessionMessenger
    private let systemCoordinator: SystemCoordinator

    private weak var appModel: AppModel?

    init?(_ groupSession: GroupSession<SharePlayTogether>, appModel: AppModel) async {
        guard let groupSystemCoordinator = await groupSession.systemCoordinator else {
            return nil
        }
        session = groupSession
        messenger = GroupSessionMessenger(session: session, deliveryMode: .reliable)
        systemCoordinator = groupSystemCoordinator
        self.appModel = appModel

        observeMessages()
        observeArrivingParticipants()

        systemCoordinator.configuration.supportsGroupImmersiveSpace = true
        systemCoordinator.configuration.spatialTemplatePreference = .sideBySide

        session.join()
    }

    func leave() {
        session.leave()
    }

    func send(_ message: SharedHandoverMessage) {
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
            for await (message, _) in messenger.messages(of: SharedHandoverMessage.self) {
                appModel?.receive(message)
            }
        }
    }

    private func observeArrivingParticipants() {
        Task.immediate(name: "SharePlay participant observation") {
            var previous = Set<Participant>()
            for await active in session.$activeParticipants.values {
                let remote = active.filter { $0.id != session.localParticipant.id }
                defer { previous = remote }
                let arrived = remote.subtracting(previous)
                guard !arrived.isEmpty, let message = appModel?.catchUpMessage else { continue }
                do {
                    try await messenger.send(message, to: .only(arrived))
                } catch {
                    print("❌ Failed to send SharePlay catch-up: \(error)")
                }
            }
        }
    }
}
