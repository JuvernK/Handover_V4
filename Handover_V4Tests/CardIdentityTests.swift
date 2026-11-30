@testable import Handover_V4
import Testing

struct CardIdentityTests {
    @Test func orbitReadingOrderMatchesAuthoredPOINames() {
        #expect(ClinicalCard.allCases.map(\.rawValue) == [
            "Situation", "Related_Background", "Vitals", "Infusions", "Lines",
            "Labs", "Systems", "Plan", "Escalation"
        ])
    }

    @Test func basicInformationIsAnAuthoredPOIButNotAClinicalCard() {
        #expect(ClinicalCard.basicInformationName == "Basic_Information")
        #expect(ClinicalCard(rawValue: ClinicalCard.basicInformationName) == nil)
    }

    @Test func everyCardBelongsToItsSBARGroup() {
        #expect(ClinicalCard.allCases.map(\.group) == [
            .situation, .background, .assessment, .assessment, .assessment,
            .assessment, .assessment, .recommendation, .recommendation
        ])
    }

    @Test func sbarGroupsCoverEveryClinicalCardOnce() {
        #expect(SBARGroup.situation.poiNames == ["Situation"])
        #expect(SBARGroup.background.poiNames == ["Related_Background"])
        #expect(SBARGroup.assessment.poiNames == ["Vitals", "Infusions", "Lines", "Labs", "Systems"])
        #expect(SBARGroup.recommendation.poiNames == ["Plan", "Escalation"])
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

    @Test func sharedEnumsKeepTheirWireValues() {
        #expect(PresentationMode.allCases.map(\.rawValue) == ["dashboard", "spatial", "orbit"])
        #expect(ISBARSectionID.allCases.map(\.rawValue) == [
            "introduction", "situation", "background", "assessment", "recommendation"
        ])
    }
}
