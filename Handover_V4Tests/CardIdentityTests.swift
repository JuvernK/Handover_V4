@testable import Handover_V4
import Testing

struct CardIdentityTests {
    @Test func orbitReadingOrderMatchesAuthoredPOINames() {
        #expect(OrbitCard.allCases.map(\.rawValue) == [
            "Situation", "Related_Background", "Vitals", "Infusions", "Lines",
            "Labs", "Systems", "Plan", "Escalation"
        ])
    }

    @Test func spatialSectionsMapToAuthoredPOINames() {
        #expect(SectionID.allCases.map(\.poiName) == [
            "Vitals", "Related_Background", "Infusions", "Lines", "Labs", "Systems", "Plan", "Escalation"
        ])
        let orbitNames = Set(OrbitCard.allCases.map(\.rawValue))
        #expect(SectionID.allCases.allSatisfy { orbitNames.contains($0.poiName) })
    }

    @Test func sbarGroupsCoverEveryClinicalCardOnce() {
        #expect(SBARGroup.situation.poiNames == ["Situation"])
        #expect(SBARGroup.background.poiNames == ["Related_Background"])
        #expect(SBARGroup.assessment.poiNames == ["Vitals", "Infusions", "Lines", "Labs", "Systems"])
        #expect(SBARGroup.recommendation.poiNames == ["Plan", "Escalation"])
        let grouped = SBARGroup.allCases.flatMap(\.poiNames)
        #expect(grouped.sorted() == OrbitCard.allCases.map(\.rawValue).sorted())
        #expect(SectionID.allCases.allSatisfy { $0.sbarGroup.poiNames.contains($0.poiName) })
    }

    @Test func onlyEquipmentBackedCardsHighlightSources() {
        let sources = Dictionary(uniqueKeysWithValues: OrbitCard.allCases.map { ($0, $0.equipmentNames) })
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
