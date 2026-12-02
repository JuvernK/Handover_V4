import Foundation
@testable import Handover_V4
import Testing

struct CardLinkTests {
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
        for (source, target) in [("a", "b"), ("a", "b"), ("b", "a")] {
            model.selectLinkItem(source)
            model.selectLinkItem(target)
        }
        #expect(model.cardLinks == [CardLink(source: "a", target: "b"), CardLink(source: "b", target: "a")])
    }

    @Test func tapsDoNothingOutsideLinkMode() {
        let model = AppModel()
        model.presentationMode = .spatial
        model.selectLinkItem("a")
        model.selectLinkItem("b")
        #expect(model.cardLinks.isEmpty && model.linkSource == nil)
    }

    @Test func turningLinkModeOffDropsThePendingSourceButKeepsLinks() {
        let model = linkingModel()
        model.selectLinkItem("a")
        model.selectLinkItem("b")
        model.selectLinkItem("c")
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
        model.selectLinkItem("a")
        model.selectLinkItem("b")
        model.selectLinkItem("c")
        model.clearCardLinks()
        #expect(model.cardLinks.isEmpty && model.linkSource == nil)
    }

    @Test func linksAreSharedButLinkModeAndThePendingSourceAreNot() {
        let model = linkingModel()
        model.selectLinkItem("a")
        model.selectLinkItem("b")
        model.selectLinkItem("c")
        #expect(model.currentSnapshot.links == [CardLink(source: "a", target: "b")])

        let other = AppModel()
        other.apply(model.currentSnapshot)
        #expect(other.cardLinks == model.cardLinks)
        #expect(!other.isLinkingItems && other.linkSource == nil)
    }
}

struct CardLinkItemCardTests {
    @Test func everyLinkableItemMapsToTheCardThatShowsIt() throws {
        let patient = try #require(AppModel().patient)
        #expect(patient.card(forLinkItem: "p2-vital-5") == .vitals)
        #expect(patient.card(forLinkItem: "p2-inf-1") == .infusions)
        #expect(patient.card(forLinkItem: "p2-lab-3") == .labs)
        #expect(patient.card(forLinkItem: "p2-sys-4") == .systems)
        #expect(patient.card(forLinkItem: "p2-plan-2") == .plan)
        #expect(patient.card(forLinkItem: patient.lines[0].id) == .lines)
        #expect(patient.card(forLinkItem: "p2.escalation.trigger.1") == .escalation)
        #expect(patient.card(forLinkItem: "p2.situation.diagnosis") == .situation)
        #expect(patient.card(forLinkItem: "p2.background.history.0") == .background)
        #expect(patient.card(forLinkItem: "p3.escalation.trigger.1") == nil)
        #expect(patient.card(forLinkItem: "unknown") == nil)
    }
}
