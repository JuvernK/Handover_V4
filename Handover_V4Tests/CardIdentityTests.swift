import Foundation
@testable import Handover_V4
import Testing

struct CardIdentityTests {
    @Test func orbitReadingOrderMatchesAuthoredPOINames() {
        #expect(ClinicalCard.allCases.map(\.rawValue) == [
            "Situation", "Related_Background", "Vitals", "Infusions", "Lines",
            "Labs", "Systems", "Plan", "Escalation", "Family"
        ])
    }

    @Test func everyCardHasAnAuthoredPointOfInterest() throws {
        let scene = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "Packages/RealityKitContent/Sources/RealityKitContent")
            .appending(path: "RealityKitContent.rkassets/Immersive.usda")
        let source = try String(contentsOf: scene, encoding: .utf8)
        for name in ClinicalCard.allCases.map(\.rawValue) + [ClinicalCard.basicInformationName] {
            #expect(source.contains("string name = \"\(name)\""), "No authored POI named \(name)")
        }
    }

    @Test func basicInformationIsAnAuthoredPOIButNotAClinicalCard() {
        #expect(ClinicalCard.basicInformationName == "Basic_Information")
        #expect(ClinicalCard(rawValue: ClinicalCard.basicInformationName) == nil)
    }

    @Test func everyCardBelongsToItsSBARGroup() {
        #expect(ClinicalCard.allCases.map(\.group) == [
            .situation, .background, .assessment, .assessment, .assessment,
            .assessment, .assessment, .recommendation, .recommendation, .recommendation
        ])
    }

    @Test func sbarGroupsCoverEveryClinicalCardOnce() {
        #expect(SBARGroup.situation.poiNames == ["Situation"])
        #expect(SBARGroup.background.poiNames == ["Related_Background"])
        #expect(SBARGroup.assessment.poiNames == ["Vitals", "Infusions", "Lines", "Labs", "Systems"])
        #expect(SBARGroup.recommendation.poiNames == ["Plan", "Escalation", "Family"])
        let grouped = SBARGroup.allCases.flatMap(\.poiNames)
        #expect(grouped.sorted() == ClinicalCard.allCases.map(\.rawValue).sorted())
        #expect(ClinicalCard.allCases.allSatisfy { $0.group.poiNames.contains($0.rawValue) })
    }

    @Test func onlyEquipmentBackedCardsHighlightSources() {
        let sources = Dictionary(uniqueKeysWithValues: ClinicalCard.allCases.map { ($0, $0.equipmentNames) })
        #expect(sources[.vitals] == ["MachineB"])
        #expect(sources[.infusions] == ["InfusionPump", "MachineF"])
        #expect(sources[.lines] == ["IVDrip"])
        #expect(sources[.systems] == ["Ventilator"])
        #expect(sources.filter { !$0.value.isEmpty }.count == 4)
    }

    @Test func everyMachineOpensTheOneCardItIsTheSourceOf() {
        let machines = ClinicalCard.allCases.flatMap(\.equipmentNames)
        #expect(Set(machines).count == machines.count)
        for card in ClinicalCard.allCases {
            #expect(card.equipmentNames.allSatisfy { ClinicalCard(equipmentName: $0) == card })
        }
        #expect(ClinicalCard(equipmentName: "Bed") == nil)
    }

    @Test func sharedEnumsKeepTheirWireValues() {
        #expect(PresentationMode.allCases.map(\.rawValue) == ["dashboard", "spatial"])
        #expect(ISBARSectionID.allCases.map(\.rawValue) == [
            "introduction", "situation", "background", "assessment", "recommendation"
        ])
    }
}
