import Foundation

enum ClinicalCard: String, CaseIterable, Identifiable, Codable, Sendable {
    case situation = "Situation"
    case background = "Related_Background"
    case vitals = "Vitals"
    case infusions = "Infusions"
    case lines = "Lines"
    case labs = "Labs"
    case systems = "Systems"
    case plan = "Plan"
    case escalation = "Escalation"
    case family = "Family"

    static let basicInformationName = "Basic_Information"

    var id: String { rawValue }

    var group: SBARGroup {
        switch self {
        case .situation: .situation
        case .background: .background
        case .vitals, .infusions, .lines, .labs, .systems: .assessment
        case .plan, .escalation, .family: .recommendation
        }
    }

    var title: String {
        switch self {
        case .situation: "Situation"
        case .background: "Related Background"
        case .vitals: "Vitals"
        case .infusions: "Medications"
        case .lines: "Lines & Access"
        case .labs: "Abnormal Labs"
        case .systems: "Systems Assessment"
        case .plan: "Treatment Plan"
        case .escalation: "Escalation"
        case .family: "Family"
        }
    }

    var equipmentNames: Set<String> {
        switch self {
        case .vitals: ["MachineB"]
        case .infusions: ["InfusionPump", "MachineF"]
        case .lines: ["IVDrip"]
        case .systems: ["Ventilator"]
        default: []
        }
    }

    init?(equipmentName: String) {
        guard let card = Self.allCases.first(where: { $0.equipmentNames.contains(equipmentName) }) else { return nil }
        self = card
    }
}
