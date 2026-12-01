@testable import Handover_V4
import Testing

struct AppModelTests {
    @Test func selectsTheRequestedBedOrFallsBackToTheFirst() {
        #expect(AppModel(initialBedNumber: "BED-03").patient?.bedNumber == "BED-03")
        #expect(AppModel(initialBedNumber: "BED-99").patient?.bedNumber == "BED-01")
    }

    @Test func basicInformationIsAlwaysOpen() {
        let model = AppModel()
        model.setSpatialCard("Basic_Information", isExpanded: false)
        #expect(model.isCardExpanded("Basic_Information"))
        model.enterOrbitView()
        #expect(model.isCardExpanded("Basic_Information"))
    }

    @Test func sbarRailTogglesAWholeGroup() {
        let model = AppModel()
        model.presentationMode = .spatial
        model.toggleSBARGroup(.assessment)
        #expect(SBARGroup.assessment.poiNames.allSatisfy { !model.isCardExpanded($0) })
        #expect(model.isCardExpanded("Plan"))
        model.setSpatialCard("Vitals", isExpanded: true)
        model.toggleSBARGroup(.assessment)
        #expect(SBARGroup.assessment.poiNames.allSatisfy { model.isCardExpanded($0) })
    }

    @Test func allButtonCoversEveryGroupButNotTheIntroduction() {
        let model = AppModel()
        model.presentationMode = .spatial
        model.toggleAllSpatialCards()
        #expect(ClinicalCard.allCases.allSatisfy { !model.isCardExpanded($0.rawValue) })
        #expect(model.isCardExpanded("Basic_Information"))
    }

    @Test func enteringAModeResetsItsDisclosure() {
        let model = AppModel()
        model.presentationMode = .spatial
        model.setSpatialCard("Labs", isExpanded: false)
        model.dashboard.toggleAll()
        model.presentationMode = .dashboard
        #expect(model.dashboard == DashboardPresentationState())
        model.presentationMode = .spatial
        #expect(model.collapsedSpatialCards.isEmpty)
    }

    @Test func orbitShowsOnlyItsFrontCard() {
        let model = AppModel()
        model.enterOrbitView()
        #expect(!model.isCardExpanded("Situation"))
        #expect(!model.isCardExpanded("Vitals"))
    }

    @Test func snapshotCarriesSharedStateButNoOrbitOutsideOrbit() {
        let model = AppModel()
        model.wantsImmersion = true
        model.presentationMode = .spatial
        model.setSpatialCard("Plan", isExpanded: false)
        let snapshot = model.currentSnapshot
        #expect(snapshot.isImmersed && snapshot.mode == .spatial)
        #expect(snapshot.collapsedSpatialCards == ["Plan"] && snapshot.orbit == nil)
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
