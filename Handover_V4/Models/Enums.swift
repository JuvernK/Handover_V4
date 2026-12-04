import Foundation

enum Gender: String, Codable, CaseIterable {
    case male
    case female
}

enum AcuityLevel: String, Codable, CaseIterable {
    case stable
    case critical
}

enum Trajectory: String, Codable, CaseIterable {
    case improving
    case stable
    case worsening
}

enum VitalStatus: String, Codable, CaseIterable {
    case normal
    case warning
    case critical
}

enum Trend: String, Codable, CaseIterable {
    case upward = "up"
    case down
    case stable
}

enum Priority: String, Codable, CaseIterable {
    case urgent
    case routine
}

enum BodySystem: String, Codable, CaseIterable {
    case neuro
    case respiratory
    case cardiovascular
    case renal
    case gastrointestinal
    case endocrine
    case skin
    case infection

    var displayName: String {
        switch self {
        case .neuro:            return "Neuro"
        case .respiratory:      return "Respiratory"
        case .cardiovascular:   return "Cardiovascular"
        case .renal:            return "Renal / GU"
        case .gastrointestinal: return "Gastrointestinal"
        case .endocrine:        return "Endocrine"
        case .skin:             return "Skin / Wound"
        case .infection:        return "Infection"
        }
    }
}

enum CodeStatus: Codable, Hashable {
    case fullCode
    case dnr
    case custom(String)

    var displayText: String {
        switch self {
        case .fullCode:         return "Full Code"
        case .dnr:              return "DNR"
        case .custom(let text): return text
        }
    }

    private enum CodingKeys: String, CodingKey {
        case type, details
    }

    private enum CodeStatusType: String, Codable {
        case fullCode, dnr, custom
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(CodeStatusType.self, forKey: .type)
        switch type {
        case .fullCode: self = .fullCode
        case .dnr:      self = .dnr
        case .custom:
            let details = try container.decode(String.self, forKey: .details)
            self = .custom(details)
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .fullCode: try container.encode(CodeStatusType.fullCode, forKey: .type)
        case .dnr:      try container.encode(CodeStatusType.dnr, forKey: .type)
        case .custom(let details):
            try container.encode(CodeStatusType.custom, forKey: .type)
            try container.encode(details, forKey: .details)
        }
    }
}
