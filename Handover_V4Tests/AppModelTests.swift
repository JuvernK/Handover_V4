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
        model.presentationMode = .orbit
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
        model.presentationMode = .orbit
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
        model.presentationMode = .orbit
        let start = model.currentSnapshot.orbit
        model.orbit.scrub(to: 2.4)
        #expect(start != nil && model.currentSnapshot.orbit == start)
    }

    @Test func snapshotKeepsTheOrbitTargetAfterImmersionCloses() {
        let model = AppModel()
        model.presentationMode = .orbit
        let start = model.currentSnapshot.orbit
        model.orbit.leave()
        #expect(start != nil && model.currentSnapshot.orbit == start)
    }
}
