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
    /// Spatial mode shows the cards either at their equipment or on the Orbit carousel.
    var isOrbitViewEnabled = false {
        didSet { updateOrbitActivity() }
    }
    var isOrbitActive: Bool { presentationMode == .spatial && isOrbitViewEnabled }
    @ObservationIgnored private var wasOrbitActive = false
    let orbit = OrbitController()
    private(set) var collapsedSpatialCards: Set<String> = []
    var dashboard = DashboardPresentationState()
    var dashboardOrder = DashboardBoardState()
    private(set) var cardLinks: [CardLink] = []
    /// Shared offsets of dragged room cards from their points of interest. Cleared when the room closes.
    private(set) var roomCardOffsets: [String: SIMD3<Float>] = [:]
    /// Local to this device: while on, tapping room card items draws links instead of collapsing cards.
    var isLinkingItems = false {
        didSet { if !isLinkingItems { linkSource = nil } }
    }
    /// The item tapped first, waiting for its target. Local to this device and never shared.
    private(set) var linkSource: String?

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
        isLinkingItems = false
        switch mode {
        case .spatial: collapsedSpatialCards = []
        case .dashboard: dashboard = DashboardPresentationState()
        }
        updateOrbitActivity()
    }

    private func updateOrbitActivity() {
        guard isOrbitActive != wasOrbitActive else { return }
        wasOrbitActive = isOrbitActive
        if isOrbitActive {
            isLinkingItems = false
            orbit.enter()
        } else {
            orbit.leave()
        }
    }

    /// Room cards that are expanded beside their title, in SBAR order. All start expanded.
    var selectedRoomCards: [ClinicalCard] {
        guard presentationMode == .spatial, !isOrbitActive else { return [] }
        return ClinicalCard.allCases.filter { !collapsedSpatialCards.contains($0.rawValue) }
    }

    func isCardExpanded(_ name: String) -> Bool {
        if name == ClinicalCard.basicInformationName { return true }
        if isOrbitActive { return orbit.state.expandedCard?.rawValue == name }
        return !collapsedSpatialCards.contains(name)
    }

    /// Collapses an expanded room card to its title, or expands it again.
    func toggleRoomCard(_ card: ClinicalCard) {
        if collapsedSpatialCards.contains(card.rawValue) {
            collapsedSpatialCards.remove(card.rawValue)
        } else {
            collapsedSpatialCards.insert(card.rawValue)
        }
    }

    /// Links are drawn and shown on the room cards in Spatial mode, not in Orbit or the Dashboard.
    var canLinkItems: Bool { presentationMode == .spatial && !isOrbitActive }

    /// The first tap picks the source, the second draws source to target. Tapping the source again cancels.
    func selectLinkItem(_ item: String) {
        guard isLinkingItems else { return }
        guard let source = linkSource else {
            linkSource = item
            return
        }
        linkSource = nil
        let link = CardLink(source: source, target: item)
        guard source != item, !cardLinks.contains(link) else { return }
        cardLinks.append(link)
    }

    func moveRoomCard(_ name: String, to offset: SIMD3<Float>) {
        roomCardOffsets[name] = offset
    }

    func clearCardLinks() {
        cardLinks.removeAll()
        linkSource = nil
    }

    func immersiveSceneDidLoad() {
        guard isOrbitActive else { return }
        orbit.enter()
        if let target = sessionController?.sharedSnapshot.orbit {
            orbit.adopt(target)
        }
    }

    func immersiveSpaceDidClose() {
        if immersiveSpaceState == .open {
            wantsImmersion = false
        }
        isLinkingItems = false
        roomCardOffsets.removeAll()
        immersiveSpaceState = .closed
    }

    private var sessionController: SessionController?
    var isActivatingSharePlay = false
    var sharePlayErrorMessage: String?

    var isSharePlayActive: Bool {
        sessionController != nil
    }

    var currentSnapshot: SharedHandoverSnapshot {
        SharedHandoverSnapshot(
            isImmersed: wantsImmersion,
            mode: presentationMode,
            isOrbitViewEnabled: isOrbitViewEnabled,
            orbit: isOrbitActive ? orbit.state.sharedTarget : nil,
            collapsedSpatialCards: collapsedSpatialCards,
            dashboard: dashboard,
            dashboardOrder: dashboardOrder,
            links: cardLinks,
            roomCardOffsets: roomCardOffsets
        )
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

    func apply(_ snapshot: SharedHandoverSnapshot) {
        wantsImmersion = snapshot.isImmersed
        presentationMode = snapshot.mode
        isOrbitViewEnabled = snapshot.isOrbitViewEnabled
        collapsedSpatialCards = snapshot.collapsedSpatialCards
        dashboard = snapshot.dashboard
        dashboardOrder = snapshot.dashboardOrder
        cardLinks = snapshot.links
        roomCardOffsets = snapshot.roomCardOffsets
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
                sessionController?.publish(snapshot)
            }
        }
    }

    private func observeGroupSessions() async {
        for await session in SharePlayTogether.sessions() {
            guard let sessionController = await SessionController(session, appModel: self) else {
                continue
            }
            self.sessionController?.end()
            self.sessionController = sessionController

            Task.immediate(name: "session state observation") {
                for await state in session.$state.values {
                    guard self.sessionController?.session.id == session.id else {
                        return
                    }
                    if case .invalidated = state {
                        sessionController.end()
                        self.sessionController = nil
                        return
                    }
                }
            }
        }
    }
}
