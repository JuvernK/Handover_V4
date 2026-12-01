@testable import Handover_V4
import Testing

struct AppModelTests {
    @Test func selectsTheRequestedBedOrFallsBackToTheFirst() {
        #expect(AppModel(initialBedNumber: "BED-03").patient?.bedNumber == "BED-03")
        #expect(AppModel(initialBedNumber: "BED-99").patient?.bedNumber == "BED-01")
    }

    @Test func roomCardsStartCollapsedAndEachOpensItsOwnReadingWindow() {
        let model = AppModel()
        model.presentationMode = .spatial
        #expect(model.selectedRoomCards.isEmpty)
        model.toggleRoomCard(.infusions)
        model.toggleRoomCard(.vitals)
        #expect(model.selectedRoomCards == [.vitals, .infusions])
    }

    @Test func tappingAnOpenRoomCardAgainClosesOnlyThatCard() {
        let model = AppModel()
        model.presentationMode = .spatial
        model.toggleRoomCard(.vitals)
        model.toggleRoomCard(.labs)
        model.toggleRoomCard(.vitals)
        #expect(model.selectedRoomCards == [.labs])
        model.toggleRoomCard(.vitals)
        #expect(model.selectedRoomCards == [.vitals, .labs])
    }

    @Test func enteringAModeResetsItsDisclosure() {
        let model = AppModel()
        model.presentationMode = .spatial
        model.toggleRoomCard(.labs)
        model.dashboard.toggleAll()
        model.presentationMode = .dashboard
        #expect(model.dashboard == DashboardPresentationState())
        model.presentationMode = .spatial
        #expect(model.selectedRoomCards.isEmpty)
    }

    @Test func readingRequiresAnOpenICUThatTheUserHasNotExited() {
        let model = AppModel()
        model.presentationMode = .spatial
        model.toggleRoomCard(.vitals)
        model.wantsImmersion = true
        #expect(model.roomCardsForReading.isEmpty)

        model.immersiveSpaceState = .open
        #expect(model.roomCardsForReading == [.vitals])

        model.wantsImmersion = false
        #expect(model.roomCardsForReading.isEmpty)
        #expect(model.selectedRoomCards == [.vitals])
    }

    @Test func orbitPreservesTheRoomSelectionForWhenItIsTurnedOff() {
        let model = AppModel()
        model.presentationMode = .spatial
        model.toggleRoomCard(.vitals)
        model.isOrbitViewEnabled = true
        #expect(model.selectedRoomCards.isEmpty)
        #expect(model.orbit.state.expandedCard == nil)
        model.isOrbitViewEnabled = false
        #expect(model.selectedRoomCards == [.vitals])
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
        #expect(otherModel.selectedRoomCards == [.plan])
    }

    @Test func aSnapshotWithSeveralOpenCardsOpensAllOfThemInReadingOrder() {
        let model = AppModel()
        model.apply(SharedHandoverSnapshot(mode: .spatial, collapsedSpatialCards: ["Situation"]))
        #expect(model.selectedRoomCards.first == .background)
        #expect(model.selectedRoomCards.count == ClinicalCard.allCases.count - 1)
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
        model.dashboard.expandedConcerns.insert("sys-resp")
        #expect(model.currentSnapshot.dashboard.expandedConcerns == ["sys-resp"])
        model.presentationMode = .spatial
        model.presentationMode = .dashboard
        #expect(model.dashboard.expandedConcerns.isEmpty)
    }
}

private extension AppModel {
    func enterOrbitView() {
        presentationMode = .spatial
        isOrbitViewEnabled = true
    }
}
