import Foundation
@testable import Handover_V4
import Testing

struct CardLinkTests {
    private let lactate = "p2-lab-3"
    private let plan = "p2-plan-2"
    private let map = "p2-vital-5"

    private func linkingModel() -> AppModel {
        let model = AppModel()
        model.presentationMode = .spatial
        model.isLinkingItems = true
        return model
    }

    @Test func twoTapsDrawADirectedLink() {
        let model = linkingModel()
        model.selectLinkItem("p2-vital-5")
        #expect(model.linkSource == "p2-vital-5" && model.cardLinks.isEmpty)
        model.selectLinkItem("p2-lab-3")
        #expect(model.cardLinks == [CardLink(source: "p2-vital-5", target: "p2-lab-3")])
        #expect(model.linkSource == nil)
    }

    @Test func tappingTheSourceAgainCancelsWithoutALink() {
        let model = linkingModel()
        model.selectLinkItem("p2-lab-3")
        model.selectLinkItem("p2-lab-3")
        #expect(model.cardLinks.isEmpty && model.linkSource == nil)
    }

    @Test func duplicatesAreIgnoredButTheReverseDirectionIsKept() {
        let model = linkingModel()
        let link = CardLink(source: lactate, target: plan)
        model.selectLinkItem(lactate)
        model.selectLinkItem(plan)
        model.selectLinkItem(lactate)
        model.selectLinkItem(plan)
        #expect(model.cardLinks == [link] && model.linkSource == lactate)

        model.changeLinkStart()
        model.selectLinkItem(plan)
        model.selectLinkItem(lactate)
        #expect(model.cardLinks == [link, CardLink(source: plan, target: lactate)])
    }

    @Test func tapsDoNothingOutsideLinkMode() {
        let model = AppModel()
        model.presentationMode = .spatial
        model.selectLinkItem(lactate)
        model.selectLinkItem(plan)
        #expect(model.cardLinks.isEmpty && model.linkSource == nil)
    }

    @Test func turningLinkModeOffDropsThePendingSourceButKeepsLinks() {
        let model = linkingModel()
        model.selectLinkItem(lactate)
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
        model.selectLinkItem(lactate)
        model.selectLinkItem(plan)
        model.selectLinkItem(map)
        model.clearCardLinks()
        #expect(model.cardLinks.isEmpty && model.linkSource == nil && !model.canUndoCardLink)
    }

    @Test func expandingTheDestinationKeepsTheStartAndOnlyCrossCardLinksAreAllowed() {
        let model = linkingModel()
        model.toggleRoomCard(.plan)
        model.selectLinkItem(lactate)
        model.selectLinkItem("p2-lab-4")
        #expect(model.linkSource == lactate && model.cardLinks.isEmpty)
        #expect(!model.isCardExpanded(ClinicalCard.plan.rawValue))
        model.toggleRoomCard(.plan)
        #expect(model.linkSource == lactate && model.isLinkingItems)
        model.selectLinkItem(plan)
        #expect(model.cardLinks == [CardLink(source: lactate, target: plan)])
    }

    @Test func changingTheStartLetsTheNextPinchPickANewStart() {
        let model = linkingModel()
        model.selectLinkItem(lactate)
        #expect(model.linkSourceDescription == "Abnormal Labs · Lactate")
        model.changeLinkStart()
        #expect(model.linkSource == nil && model.currentSnapshot.linkSources.isEmpty)
        model.selectLinkItem(plan)
        #expect(model.linkSource == plan && model.cardLinks.isEmpty)
    }

    @Test func undoRemovesOnlyTheLastLinkAndRestoresItsStart() {
        let model = linkingModel()
        model.selectLinkItem(map)
        model.selectLinkItem(plan)
        model.selectLinkItem(lactate)
        model.selectLinkItem(plan)
        model.isLinkingItems = false
        #expect(model.canUndoCardLink)
        model.undoCardLink()
        #expect(model.cardLinks == [CardLink(source: map, target: plan)])
        #expect(model.isLinkingItems && model.linkSource == lactate && !model.canUndoCardLink)
        model.selectLinkItem(map)
        #expect(model.cardLinks.contains(CardLink(source: lactate, target: map)))
    }

    @Test func aSharedStartIsVisibleWithoutArmingTheOtherParticipant() {
        let model = linkingModel()
        model.selectLinkItem(lactate)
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
        model.selectLinkItem(lactate)
        model.selectLinkItem(plan)
        let other = linkingModel()
        other.selectLinkItem(lactate)
        other.selectLinkItem(plan)
        model.apply(other.currentSnapshot)
        model.undoCardLink()
        #expect(!model.canUndoCardLink && model.linkSource == nil)
        #expect(model.cardLinks == [CardLink(source: lactate, target: plan)])
    }

    @Test func disconnectedParticipantsStopShowingTheirStart() {
        let model = linkingModel()
        let participant = UUID()
        var snapshot = model.currentSnapshot
        snapshot.linkSources = [participant: lactate]
        model.apply(snapshot)
        model.setActiveLinkParticipants([participant])
        #expect(model.isRemoteLinkSource(lactate))
        model.setActiveLinkParticipants([])
        #expect(!model.isRemoteLinkSource(lactate))
    }
}

struct CardLinkItemCardTests {
    @Test func everyLinkableItemMapsToTheCardThatShowsIt() throws {
        let model = AppModel()
        let patient = try #require(model.patient)
        #expect(model.card(forLinkItem: "p2-vital-5") == .vitals)
        #expect(model.card(forLinkItem: "p2-inf-1") == .infusions)
        #expect(model.card(forLinkItem: "p2-lab-3") == .labs)
        #expect(model.card(forLinkItem: "p2-sys-4") == .systems)
        #expect(model.card(forLinkItem: "p2-plan-2") == .plan)
        #expect(model.card(forLinkItem: patient.displayedLines[0].id) == .lines)
        #expect(model.card(forLinkItem: "p2.escalation.trigger.1") == .escalation)
        #expect(model.card(forLinkItem: "p2.situation.diagnosis") == .situation)
        #expect(model.card(forLinkItem: "p2.background.history.0") == .background)
        #expect(model.card(forLinkItem: "p2.escalation.trigger.99") == nil)
        #expect(model.card(forLinkItem: "p3.escalation.trigger.1") == nil)
        #expect(model.card(forLinkItem: "unknown") == nil)
    }
}
