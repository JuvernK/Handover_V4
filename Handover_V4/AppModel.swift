import Foundation
import GroupActivities
import Observation
import Combine

@MainActor
@Observable
class AppModel {
    let immersiveSpaceID = "ImmersiveSpace"
    enum ImmersiveSpaceState {
        case closed
        case inTransition
        case open
    }
    var immersiveSpaceState = ImmersiveSpaceState.closed

    var wantsImmersion = false

    var presentationMode = PresentationMode.dashboard {
        didSet {
            guard oldValue != presentationMode else { return }
            enter(presentationMode)
        }
    }
    let orbit = OrbitController()
    var collapsedSpatialCards: Set<String> = []
    var dashboard = DashboardPresentationState()
    var dashboardOrder = DashboardBoardState()

    let patient: Patient?

    init(initialBedNumber: String = "BED-02") {
        let patients: [Patient]
        do {
            patients = try PatientDataLoader.load()
        } catch {
            print("⚠️ Failed to load patients: \(error)")
            patients = []
        }
        patient = patients.first { $0.bedNumber == initialBedNumber } ?? patients.first
        Task(name: "group session observation") {
            await observeGroupSessions()
        }
        observeLocalChanges()
    }

    private func enter(_ mode: PresentationMode) {
        if mode == .orbit {
            orbit.enter()
        } else {
            orbit.leave()
        }
        switch mode {
        case .spatial: collapsedSpatialCards = []
        case .dashboard: dashboard = DashboardPresentationState()
        case .orbit: break
        }
    }

    func isCardExpanded(_ name: String) -> Bool {
        if name == ClinicalCard.basicInformationName { return true }
        if presentationMode == .orbit {
            return orbit.state.expandedCard?.rawValue == name
        }
        return !collapsedSpatialCards.contains(name)
    }

    func setSpatialCard(_ name: String, isExpanded: Bool) {
        if isExpanded {
            collapsedSpatialCards.remove(name)
        } else {
            collapsedSpatialCards.insert(name)
        }
    }

    func toggleSBARGroup(_ group: SBARGroup) {
        toggleSpatialCards(group.poiNames)
    }

    func toggleAllSpatialCards() {
        toggleSpatialCards(SBARGroup.allCases.flatMap(\.poiNames))
    }

    private func toggleSpatialCards(_ names: [String]) {
        let allExpanded = collapsedSpatialCards.isDisjoint(with: names)
        for name in names {
            setSpatialCard(name, isExpanded: !allExpanded)
        }
    }

    func immersiveSceneDidLoad() {
        guard presentationMode == .orbit else { return }
        orbit.enter()
        if replica.isActive, let target = replica.shared.orbit {
            orbit.adopt(target)
        }
    }

    func immersiveSpaceDidClose() {
        if immersiveSpaceState == .open {
            wantsImmersion = false
        }
        immersiveSpaceState = .closed
    }

    private var sessionController: SessionController?
    @ObservationIgnored private var replica = SharedHandoverReplica()
    var isActivatingSharePlay = false
    var sharePlayErrorMessage: String?

    var isSharePlayActive: Bool {
        sessionController != nil
    }

    var currentSnapshot: SharedHandoverSnapshot {
        SharedHandoverSnapshot(
            isImmersed: wantsImmersion,
            mode: presentationMode,
            orbit: presentationMode == .orbit ? (orbit.state.target ?? replica.shared.orbit) : nil,
            collapsedSpatialCards: collapsedSpatialCards,
            dashboard: dashboard,
            dashboardOrder: dashboardOrder
        )
    }

    var catchUpMessage: SharedHandoverMessage? {
        replica.catchUp
    }

    func leaveSharePlay() {
        sessionController?.leave()
    }

    func activateSharePlay() async {
        guard !isSharePlayActive, !isActivatingSharePlay else { return }
        isActivatingSharePlay = true
        sharePlayErrorMessage = nil
        defer { isActivatingSharePlay = false }

        do {
            _ = try await SharePlayTogether().activate()
        } catch {
            sharePlayErrorMessage = "SharePlay could not be started: \(error.localizedDescription)"
        }
    }

    func receive(_ message: SharedHandoverMessage) {
        guard let snapshot = replica.receive(message) else { return }
        wantsImmersion = snapshot.isImmersed
        presentationMode = snapshot.mode
        collapsedSpatialCards = snapshot.collapsedSpatialCards
        dashboard = snapshot.dashboard
        dashboardOrder = snapshot.dashboardOrder
        if let target = snapshot.orbit {
            orbit.adopt(target)
        }
    }

    /// Sends local changes whenever the snapshot's inputs change. `Observations` delivers one
    /// value per main-actor transaction, so a mode switch and its resets go out as one snapshot.
    private func observeLocalChanges() {
        let snapshots = Observations { [weak self] in self?.currentSnapshot }
        Task { [weak self] in
            for await snapshot in snapshots {
                guard let self, let snapshot else { return }
                if let message = replica.localChange(snapshot) {
                    sessionController?.send(message)
                }
            }
        }
    }

    private func observeGroupSessions() async {
        for await session in SharePlayTogether.sessions() {
            replica.begin(participant: session.localParticipant.id, joinedAt: .now, snapshot: currentSnapshot)
            guard let sessionController = await SessionController(session, appModel: self) else {
                replica.end()
                continue
            }
            self.sessionController = sessionController

            Task.immediate(name: "session state observation") {
                for await state in session.$state.values {
                    guard self.sessionController?.session.id == session.id else {
                        return
                    }
                    if case .invalidated = state {
                        self.sessionController = nil
                        self.replica.end()
                        return
                    }
                }
            }
        }
    }
}
