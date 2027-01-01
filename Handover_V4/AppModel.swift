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
    private(set) var followsPartnerImmersion = false
    private(set) var failedToFollowPartner = false
    private(set) var hasFailedEntry = false

    var presentationMode = PresentationMode.dashboard {
        didSet {
            guard oldValue != presentationMode else { return }
            enter(presentationMode)
        }
    }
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
    private var linkCreations: [CardLink: Set<UUID>] = [:]
    private var linkSources: [UUID: String] = [:]
    private var lastCreatedLink: (link: CardLink, creation: UUID)?
    private var linkParticipant = UUID()
    private var activeLinkParticipants: Set<UUID>?
    private let linkItems: [String: CardLinkItem]
    private(set) var roomCardOffsets: [String: SIMD3<Float>] = [:]
    private(set) var roomDashboardOffset = SIMD3<Float>.zero
    var isSeatedBySharePlay = false
    var isLinkingItems = false {
        didSet { if !isLinkingItems { cancelLinkStart() } }
    }
    var linkSource: String? { linkSources[linkParticipant] }

    let patient: Patient?

    init(initialBedNumber: String = "BED-01") {
        let patients: [Patient]
        do {
            patients = try PatientDataLoader.load()
        } catch {
            print("⚠️ Failed to load patients: \(error)")
            patients = []
        }
        let selectedPatient = patients.first { $0.bedNumber == initialBedNumber } ?? patients.first
        patient = selectedPatient
        linkItems = selectedPatient?.cardLinkItems ?? [:]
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

    var selectedRoomCards: [ClinicalCard] {
        guard presentationMode == .spatial, !isOrbitActive else { return [] }
        return ClinicalCard.allCases.filter { !collapsedSpatialCards.contains($0.rawValue) }
    }

    func isCardExpanded(_ name: String) -> Bool {
        if name == ClinicalCard.basicInformationName { return true }
        if isOrbitActive { return orbit.state.expandedCard?.rawValue == name }
        return !collapsedSpatialCards.contains(name)
    }

    func toggleRoomCard(_ card: ClinicalCard) {
        if collapsedSpatialCards.contains(card.rawValue) {
            collapsedSpatialCards.remove(card.rawValue)
        } else {
            collapsedSpatialCards.insert(card.rawValue)
        }
    }

    var canSelectMachines: Bool { presentationMode == .spatial && !isLinkingItems }

    func selectCard(_ card: ClinicalCard) {
        if isOrbitActive {
            orbit.select(card)
        } else if presentationMode == .spatial {
            toggleRoomCard(card)
        }
    }

    var canLinkItems: Bool { presentationMode == .spatial && !isOrbitActive }

    func moveRoomCard(_ name: String, to offset: SIMD3<Float>) {
        roomCardOffsets[name] = offset
    }

    func moveRoomDashboard(to offset: SIMD3<Float>) {
        roomDashboardOffset = offset
    }

    func clearCardLinks() {
        cardLinks.removeAll()
        linkCreations.removeAll()
        lastCreatedLink = nil
        cancelLinkStart()
    }

    func immersiveSceneDidLoad() {
        guard isOrbitActive else { return }
        orbit.enter()
        if let target = sessionController?.sharedSnapshot.orbit {
            orbit.adopt(target)
        }
    }

    var isInsideICU: Bool { wantsImmersion && immersiveSpaceState != .closed }

    func toggleImmersion() {
        if !wantsImmersion { followsPartnerImmersion = false }
        failedToFollowPartner = false
        hasFailedEntry = false
        wantsImmersion = immersiveSpaceState != .open
    }

    func immersiveSpaceDidFailToOpen() {
        if followsPartnerImmersion {
            failedToFollowPartner = true
        } else {
            hasFailedEntry = wantsImmersion
            wantsImmersion = false
            resetRoomLayout()
        }
        immersiveSpaceState = .closed
    }

    func sharePlayDidEnd() {
        if failedToFollowPartner { wantsImmersion = false }
        followsPartnerImmersion = false
        failedToFollowPartner = false
        if immersiveSpaceState == .closed { resetRoomLayout() }
    }

    private func resetRoomLayout() {
        roomCardOffsets.removeAll()
        roomDashboardOffset = .zero
    }

    func immersiveSpaceDidClose() {
        if immersiveSpaceState == .open {
            wantsImmersion = false
        }
        isLinkingItems = false
        resetRoomLayout()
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
            hasFailedEntry: hasFailedEntry,
            mode: presentationMode,
            isOrbitViewEnabled: isOrbitViewEnabled,
            orbit: isOrbitActive ? orbit.state.sharedTarget : nil,
            collapsedSpatialCards: collapsedSpatialCards,
            dashboard: dashboard,
            dashboardOrder: dashboardOrder,
            links: cardLinks,
            roomCardOffsets: roomCardOffsets,
            roomDashboardOffset: roomDashboardOffset,
            linkSources: linkSources,
            linkCreations: linkCreations
        )
    }

    func endCurrentSession() {
        sessionController?.end()
        sessionController = nil
        isSeatedBySharePlay = false
        sharePlayDidEnd()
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
        hasFailedEntry = snapshot.hasFailedEntry
        followsPartnerImmersion = snapshot.isImmersed
        if !snapshot.isImmersed { failedToFollowPartner = false }
        presentationMode = snapshot.mode
        isOrbitViewEnabled = snapshot.isOrbitViewEnabled
        collapsedSpatialCards = snapshot.collapsedSpatialCards
        dashboard = snapshot.dashboard
        dashboardOrder = snapshot.dashboardOrder
        cardLinks = snapshot.links
        linkSources = snapshot.linkSources
        linkCreations = snapshot.linkCreations
        if !isLinkingItems { cancelLinkStart() }
        roomCardOffsets = snapshot.roomCardOffsets
        roomDashboardOffset = snapshot.roomDashboardOffset
        if let target = snapshot.orbit {
            orbit.adopt(target)
        }
    }

    /// `Observations` delivers one value per main-actor transaction,
    /// so a mode switch and its resets go out as one snapshot.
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
                        self.endCurrentSession()
                        self.useLinkParticipant(UUID())
                        return
                    }
                }
            }
        }
    }
}

extension AppModel {
    func adopt(_ reception: SharedHandoverReception) {
        if let snapshot = reception.snapshot { apply(snapshot) }
        if reception.isPartnerImmersed && wantsImmersion { followsPartnerImmersion = true }
    }

    func card(forLinkItem item: String) -> ClinicalCard? { linkItems[item]?.card }

    var linkSourceDescription: String? {
        guard let source = linkSource, let item = linkItems[source] else { return nil }
        return "\(item.card.title) · \(item.title)"
    }

    func isLinkSource(_ item: String) -> Bool {
        linkSource == item || isRemoteLinkSource(item)
    }

    func isRemoteLinkSource(_ item: String) -> Bool {
        linkSources.contains { $0.key != linkParticipant && isPresent($0.key) && $0.value == item }
    }

    func hasLinkSource(on card: ClinicalCard) -> Bool {
        linkSources.contains { isPresent($0.key) && self.card(forLinkItem: $0.value) == card }
    }

    private func isPresent(_ participant: UUID) -> Bool {
        participant == linkParticipant || activeLinkParticipants?.contains(participant) != false
    }

    func canSelectLinkItem(_ item: String) -> Bool {
        guard canLinkItems, isLinkingItems, let targetCard = card(forLinkItem: item) else { return false }
        guard let source = linkSource, source != item else { return true }
        return card(forLinkItem: source) != targetCard && !cardLinks.contains(CardLink(source: source, target: item))
    }

    func selectLinkItem(_ item: String) {
        guard canSelectLinkItem(item) else { return }
        guard let source = linkSource else {
            linkSources[linkParticipant] = item
            return
        }
        cancelLinkStart()
        guard source != item else { return }
        let link = CardLink(source: source, target: item)
        let creation = UUID()
        cardLinks.append(link)
        linkCreations[link] = [creation]
        lastCreatedLink = (link, creation)
    }

    func cancelLinkStart() {
        linkSources[linkParticipant] = nil
    }

    var canUndoCardLink: Bool {
        guard canLinkItems, let lastCreatedLink else { return false }
        return linkCreations[lastCreatedLink.link]?.contains(lastCreatedLink.creation) == true
    }

    func undoCardLink() {
        guard canUndoCardLink, let lastCreatedLink else { return }
        let link = lastCreatedLink.link
        linkCreations[link]?.remove(lastCreatedLink.creation)
        if linkCreations[link]?.isEmpty == true {
            cardLinks.removeAll { $0 == link }
            linkCreations[link] = nil
        }
        self.lastCreatedLink = nil
        if isLinkingItems {
            linkSources[linkParticipant] = link.source
        }
    }

    func useLinkParticipant(_ participant: UUID) {
        let source = linkSource
        linkParticipant = participant
        linkSources = source.map { [participant: $0] } ?? [:]
        activeLinkParticipants = nil
    }

    func setActiveLinkParticipants(_ participants: Set<UUID>) {
        activeLinkParticipants = participants
    }
}
