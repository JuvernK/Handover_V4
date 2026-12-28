import Foundation
@testable import Handover_V4
import Testing

struct CardLinkTests {
    private let creatinine = "p1-lab-3"
    private let plan = "p1-plan-2"
    private let map = "p1-vital-5"

    private func linkingModel() -> AppModel {
        let model = AppModel()
        model.presentationMode = .spatial
        model.isLinkingItems = true
        return model
    }

    @Test func twoTapsDrawADirectedLink() {
        let model = linkingModel()
        model.selectLinkItem("p1-vital-5")
        #expect(model.linkSource == "p1-vital-5" && model.cardLinks.isEmpty)
        model.selectLinkItem("p1-lab-3")
        #expect(model.cardLinks == [CardLink(source: "p1-vital-5", target: "p1-lab-3")])
        #expect(model.linkSource == nil)
    }

    @Test func tappingTheSourceAgainCancelsWithoutALink() {
        let model = linkingModel()
        model.selectLinkItem("p1-lab-3")
        model.selectLinkItem("p1-lab-3")
        #expect(model.cardLinks.isEmpty && model.linkSource == nil)
        #expect(model.currentSnapshot.linkSources.isEmpty)
    }

    @Test func duplicatesAreIgnoredButTheReverseDirectionIsKept() {
        let model = linkingModel()
        let link = CardLink(source: creatinine, target: plan)
        model.selectLinkItem(creatinine)
        model.selectLinkItem(plan)
        model.selectLinkItem(creatinine)
        model.selectLinkItem(plan)
        #expect(model.cardLinks == [link] && model.linkSource == creatinine)

        model.cancelLinkStart()
        model.selectLinkItem(plan)
        model.selectLinkItem(creatinine)
        #expect(model.cardLinks == [link, CardLink(source: plan, target: creatinine)])
    }

    @Test func tapsDoNothingOutsideLinkMode() {
        let model = AppModel()
        model.presentationMode = .spatial
        model.selectLinkItem(creatinine)
        model.selectLinkItem(plan)
        #expect(model.cardLinks.isEmpty && model.linkSource == nil)
    }

    @Test func turningLinkModeOffDropsThePendingSourceButKeepsLinks() {
        let model = linkingModel()
        model.selectLinkItem(creatinine)
        model.selectLinkItem(plan)
        model.selectLinkItem(map)
        model.isLinkingItems = false
        #expect(model.linkSource == nil && model.cardLinks.count == 1)
    }

    @Test func leavingSpatialOrEnteringOrbitEndsLinkMode() {
        let model = linkingModel()
        model.isOrbitViewEnabled = true
        #expect(!model.isLinkingItems && !model.canLinkItems)
        model.isOrbitViewEnabled = false
        model.isLinkingItems = true
        model.presentationMode = .dashboard
        #expect(!model.isLinkingItems && !model.canLinkItems)
    }

    @Test func clearRemovesEveryLinkAndThePendingSource() {
        let model = linkingModel()
        model.selectLinkItem(creatinine)
        model.selectLinkItem(plan)
        model.selectLinkItem(map)
        model.clearCardLinks()
        #expect(model.cardLinks.isEmpty && model.linkSource == nil && !model.canUndoCardLink)
    }

    @Test func expandingTheDestinationKeepsTheStartAndOnlyCrossCardLinksAreAllowed() {
        let model = linkingModel()
        model.toggleRoomCard(.plan)
        model.selectLinkItem(creatinine)
        model.selectLinkItem("p1-lab-1")
        #expect(model.linkSource == creatinine && model.cardLinks.isEmpty)
        #expect(!model.isCardExpanded(ClinicalCard.plan.rawValue))
        model.toggleRoomCard(.plan)
        #expect(model.linkSource == creatinine && model.isLinkingItems)
        model.selectLinkItem(plan)
        #expect(model.cardLinks == [CardLink(source: creatinine, target: plan)])
    }

    @Test func cancellingTheStartLetsTheNextPinchPickANewStart() {
        let model = linkingModel()
        model.selectLinkItem(creatinine)
        #expect(model.linkSourceDescription == "Abnormal Labs · Creatinine")
        model.selectLinkItem(creatinine)
        #expect(model.linkSource == nil && model.currentSnapshot.linkSources.isEmpty)
        model.selectLinkItem(plan)
        #expect(model.linkSource == plan && model.cardLinks.isEmpty)
    }

    @Test func undoRemovesOnlyTheLastLinkAndRestoresItsStart() {
        let model = linkingModel()
        model.selectLinkItem(map)
        model.selectLinkItem(plan)
        model.selectLinkItem(creatinine)
        model.selectLinkItem(plan)
        #expect(model.canUndoCardLink)
        model.undoCardLink()
        #expect(model.cardLinks == [CardLink(source: map, target: plan)])
        #expect(model.isLinkingItems && model.linkSource == creatinine && !model.canUndoCardLink)
        model.selectLinkItem(map)
        #expect(model.cardLinks.contains(CardLink(source: creatinine, target: map)))
    }

    @Test func undoWithLinkModeOffRemovesTheLinkAndLeavesLinkModeOff() {
        let model = linkingModel()
        model.selectLinkItem(creatinine)
        model.selectLinkItem(plan)
        model.isLinkingItems = false
        #expect(model.canUndoCardLink)
        model.undoCardLink()
        #expect(model.cardLinks.isEmpty)
        #expect(!model.isLinkingItems && model.linkSource == nil)
    }

    @Test func aSharedStartIsVisibleWithoutArmingTheOtherParticipant() {
        let model = linkingModel()
        model.selectLinkItem(creatinine)
        model.selectLinkItem(plan)
        model.selectLinkItem(map)

        let other = AppModel()
        other.apply(model.currentSnapshot)
        #expect(other.cardLinks == model.cardLinks)
        #expect(other.isRemoteLinkSource(map) && other.hasLinkSource(on: .vitals))
        #expect(!other.isLinkingItems && other.linkSource == nil)
        #expect(!other.canUndoCardLink)
    }

    @Test func undoCannotRemoveALinkRecreatedByAnotherParticipant() {
        let model = linkingModel()
        model.selectLinkItem(creatinine)
        model.selectLinkItem(plan)
        let other = linkingModel()
        other.selectLinkItem(creatinine)
        other.selectLinkItem(plan)
        model.apply(other.currentSnapshot)
        model.undoCardLink()
        #expect(!model.canUndoCardLink && model.linkSource == nil)
        #expect(model.cardLinks == [CardLink(source: creatinine, target: plan)])
    }

    @Test func disconnectedParticipantsStopShowingTheirStart() {
        let model = linkingModel()
        let participant = UUID()
        var snapshot = model.currentSnapshot
        snapshot.linkSources = [participant: creatinine]
        model.apply(snapshot)
        model.setActiveLinkParticipants([participant])
        #expect(model.isRemoteLinkSource(creatinine))
        model.setActiveLinkParticipants([])
        #expect(!model.isRemoteLinkSource(creatinine))
    }
}

struct CardLinkItemCardTests {
    @Test func everyLinkableItemMapsToTheCardThatShowsIt() throws {
        let model = AppModel()
        let patient = try #require(model.patient)
        #expect(model.card(forLinkItem: "p1-vital-5") == .vitals)
        #expect(model.card(forLinkItem: "p1-inf-1") == .infusions)
        #expect(model.card(forLinkItem: "p1-lab-3") == .labs)
        #expect(model.card(forLinkItem: "p1-sys-4") == .systems)
        #expect(model.card(forLinkItem: "p1-plan-2") == .plan)
        #expect(model.card(forLinkItem: patient.displayedLines[0].id) == .lines)
        #expect(model.card(forLinkItem: "p1.escalation.trigger.1") == .escalation)
        #expect(model.card(forLinkItem: "p1.situation.diagnosis") == .situation)
        #expect(model.card(forLinkItem: "p1.background.history.0") == .background)
        #expect(model.card(forLinkItem: "p1.escalation.trigger.99") == nil)
        #expect(model.card(forLinkItem: "p4.escalation.trigger.1") == nil)
        #expect(model.card(forLinkItem: "unknown") == nil)
    }

    @Test func familyContactAndNotesAreLinkableOnTheFamilyCard() throws {
        let request = "called for any clinical deterioration"
        let patients = try PatientDataLoader.load()
        let patient = try #require(patients.first(where: { $0.family.notes.contains(request) }))
        let items = patient.cardLinkItems
        #expect(items["\(patient.id).family.contact"]?.card == .family)
        #expect(items["\(patient.id).family.contact"]?.title == patient.family.displayedContact)
        #expect(items["\(patient.id).family.notes"]?.card == .family)
        #expect(items["\(patient.id).family.notes"]?.title == "Family notes")
    }

    @Test func blankFamilyNotesAreNotLinkable() throws {
        let family: [String: Any] = ["primaryContact": "Wife", "presentAtBedside": true, "notes": " \n"]
        let patient = try Patient.fixture(replacing: "family", with: family)
        let items = patient.cardLinkItems
        #expect(items["\(patient.id).family.contact"]?.title == "Wife")
        #expect(items["\(patient.id).family.notes"] == nil)
    }
}
