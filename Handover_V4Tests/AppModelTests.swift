@testable import Handover_V4
import Testing

struct AppModelTests {
    @Test func selectsTheRequestedBedOrFallsBackToTheFirst() {
        #expect(AppModel(initialBedNumber: "BED-04").patient?.bedNumber == "BED-04")
        #expect(AppModel(initialBedNumber: "BED-99").patient?.bedNumber == "BED-01")
    }

    @Test func roomCardsStartExpandedAndCollapseIndependently() {
        let model = AppModel()
        model.presentationMode = .spatial
        #expect(model.selectedRoomCards == ClinicalCard.allCases)
        model.toggleRoomCard(.infusions)
        model.toggleRoomCard(.vitals)
        #expect(!model.selectedRoomCards.contains(.infusions) && !model.selectedRoomCards.contains(.vitals))
        #expect(model.selectedRoomCards.count == ClinicalCard.allCases.count - 2)
    }

    @Test func tappingACollapsedRoomCardExpandsOnlyThatCard() {
        let model = AppModel()
        model.presentationMode = .spatial
        model.toggleRoomCard(.vitals)
        model.toggleRoomCard(.labs)
        model.toggleRoomCard(.vitals)
        #expect(model.selectedRoomCards.contains(.vitals) && !model.selectedRoomCards.contains(.labs))
    }

    @Test func selectingACardTogglesItInTheRoomForBothParticipants() {
        let model = AppModel()
        let partner = AppModel()
        model.presentationMode = .spatial
        model.selectCard(.systems)
        partner.apply(model.currentSnapshot)
        #expect(!model.isCardExpanded("Systems") && !partner.isCardExpanded("Systems"))
        model.selectCard(.systems)
        partner.apply(model.currentSnapshot)
        #expect(model.isCardExpanded("Systems") && partner.isCardExpanded("Systems"))
    }

    @Test func selectingACardInOrbitBringsItToTheFrontForBothParticipants() {
        let model = AppModel()
        let partner = AppModel()
        model.enterOrbitView()
        model.selectCard(.systems)
        partner.apply(model.currentSnapshot)
        #expect(model.orbit.state.frontCard == .systems && partner.orbit.state.frontCard == .systems)
        #expect(model.collapsedSpatialCards.isEmpty)
    }

    @Test func machinesTakeTapsOnlyInSpatialAndNotWhileLinking() {
        let model = AppModel()
        #expect(!model.canSelectMachines)
        model.presentationMode = .spatial
        #expect(model.canSelectMachines)
        model.isLinkingItems = true
        #expect(!model.canSelectMachines)
        model.isOrbitViewEnabled = true
        #expect(model.canSelectMachines)
    }

    @Test func selectingACardDoesNothingOnTheDashboard() {
        let model = AppModel()
        let before = model.currentSnapshot
        model.selectCard(.systems)
        #expect(model.currentSnapshot == before)
    }

    @Test func expandedStateFollowsTheRoomSelectionAndKeepsTheIntroductionOpen() {
        let model = AppModel()
        model.presentationMode = .spatial
        #expect(model.isCardExpanded(ClinicalCard.vitals.rawValue))
        model.toggleRoomCard(.vitals)
        #expect(!model.isCardExpanded(ClinicalCard.vitals.rawValue))
        #expect(model.isCardExpanded(ClinicalCard.basicInformationName))
    }

    @Test func enteringAModeResetsItsDisclosure() {
        let model = AppModel()
        model.presentationMode = .spatial
        model.toggleRoomCard(.labs)
        model.dashboard.setExpanded(false, for: .assessment)
        model.presentationMode = .dashboard
        #expect(model.dashboard == DashboardPresentationState())
        model.presentationMode = .spatial
        #expect(model.selectedRoomCards == ClinicalCard.allCases)
    }

    @Test func orbitPreservesTheRoomSelectionForWhenItIsTurnedOff() {
        let model = AppModel()
        model.presentationMode = .spatial
        model.toggleRoomCard(.vitals)
        model.isOrbitViewEnabled = true
        #expect(model.selectedRoomCards.isEmpty)
        #expect(model.orbit.state.expandedCard == nil)
        model.isOrbitViewEnabled = false
        #expect(!model.selectedRoomCards.contains(.vitals))
        #expect(model.selectedRoomCards.count == ClinicalCard.allCases.count - 1)
    }

    @Test func snapshotCarriesSharedStateButNoOrbitOutsideOrbit() {
        let model = AppModel()
        model.wantsImmersion = true
        model.presentationMode = .spatial
        model.toggleRoomCard(.plan)
        let snapshot = model.currentSnapshot
        #expect(snapshot.isImmersed && snapshot.mode == .spatial)
        #expect(snapshot.orbit == nil)
        let otherModel = AppModel()
        otherModel.apply(snapshot)
        #expect(!otherModel.selectedRoomCards.contains(.plan))
        #expect(otherModel.selectedRoomCards.count == ClinicalCard.allCases.count - 1)
    }

    @Test func aSnapshotCollapsesOnlyTheCardsItNames() {
        let model = AppModel()
        model.apply(SharedHandoverSnapshot(mode: .spatial, collapsedSpatialCards: ["Situation"]))
        #expect(model.selectedRoomCards.first == .background)
        #expect(!model.selectedRoomCards.contains(.situation))
    }

    @Test func snapshotKeepsTheOrbitTargetDuringADrag() {
        let model = AppModel()
        model.enterOrbitView()
        let start = model.currentSnapshot.orbit
        model.orbit.scrub(to: 2.4)
        #expect(start != nil && model.currentSnapshot.orbit == start)
    }

    @Test func snapshotKeepsTheOrbitTargetAfterImmersionCloses() {
        let model = AppModel()
        model.enterOrbitView()
        let start = model.currentSnapshot.orbit
        model.orbit.leave()
        #expect(start != nil && model.currentSnapshot.orbit == start)
    }

    @Test func orbitViewRunsOnlyInsideSpatial() {
        let model = AppModel()
        model.isOrbitViewEnabled = true
        #expect(!model.isOrbitActive && model.currentSnapshot.orbit == nil)
        model.presentationMode = .spatial
        #expect(model.isOrbitActive && model.currentSnapshot.orbit != nil)
        model.isOrbitViewEnabled = false
        #expect(!model.isOrbitActive && model.orbit.state.phase == .inactive)
        #expect(model.currentSnapshot.orbit == nil)
    }

    @Test func appliedSnapshotStartsTheOrbitView() {
        let model = AppModel()
        model.apply(SharedHandoverSnapshot(mode: .spatial, isOrbitViewEnabled: true,
                                           orbit: OrbitTarget(card: .vitals, isExpanded: true)))
        #expect(model.isOrbitActive && model.orbit.state.frontCard == .vitals)
    }

    @Test func dashboardConcernsAreSharedAndResetOnEntry() {
        let model = AppModel()
        model.dashboard.collapsedConcerns.insert("sys-resp")
        #expect(model.currentSnapshot.dashboard.collapsedConcerns == ["sys-resp"])
        model.presentationMode = .spatial
        model.presentationMode = .dashboard
        #expect(model.dashboard.collapsedConcerns.isEmpty)
    }
}

private extension AppModel {
    func enterOrbitView() {
        presentationMode = .spatial
        isOrbitViewEnabled = true
    }
}

struct RoomCardDragTests {
    @Test func draggedRoomCardsAreSharedAndResetWhenTheRoomCloses() {
        let model = AppModel()
        model.presentationMode = .spatial
        model.moveRoomCard(ClinicalCard.plan.rawValue, to: [0.3, 0, -0.1])
        #expect(model.currentSnapshot.roomCardOffsets == [ClinicalCard.plan.rawValue: [0.3, 0, -0.1]])

        let other = AppModel()
        other.apply(model.currentSnapshot)
        #expect(other.roomCardOffsets == model.roomCardOffsets)

        model.immersiveSpaceState = .open
        model.immersiveSpaceDidClose()
        #expect(model.roomCardOffsets.isEmpty)
    }

    @Test func switchingModesInsideTheRoomKeepsTheCardsWhereTheyWereDragged() {
        let model = AppModel()
        model.presentationMode = .spatial
        model.moveRoomCard(ClinicalCard.labs.rawValue, to: [0, 0.2, 0])
        model.isOrbitViewEnabled = true
        model.isOrbitViewEnabled = false
        model.presentationMode = .dashboard
        model.presentationMode = .spatial
        #expect(model.roomCardOffsets[ClinicalCard.labs.rawValue] == [0, 0.2, 0])
    }
}
