import Foundation

struct Patient: Identifiable, Codable, Hashable {
    let id: String
    let bedNumber: String
    let mrn: String
    let name: String
    let age: Int
    let gender: Gender
    let acuity: AcuityLevel
    let trajectory: Trajectory

    let codeStatus: CodeStatus
    let allergies: [Allergy]

    let diagnosis: String
    let relatedBackground: RelatedBackground

    let handoverSummaries: HandoverSummaries?

    let avatarImageName: String?

    let icuAdmissionDate: Date

    let vitals: [VitalSign]
    let infusions: [Infusion]
    let medications: [Medication]
    var fluidBalance: FluidBalance?
    let lines: [LineAccess]
    let labs: [LabResult]
    let systems: [SystemAssessment]
    let plan: [PlanItem]
    let family: FamilyInfo
    let escalation: EscalationInfo

    static let demoReferenceDate: Date = {
            ISO8601DateFormatter().date(from: "2026-04-28T07:00:00Z")!
        }()

    var initials: String {
        let words = name.split(separator: " ").map(String.init)
        guard !words.isEmpty else { return "?" }
        if words.count == 1 {
            return String(words[0].prefix(2)).uppercased()
        }
        let first = words.first?.first.map(String.init) ?? ""
        let last = words.last?.first.map(String.init) ?? ""
        return (first + last).uppercased()
    }

    static let wardCalendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 10 * 60 * 60) ?? .gmt
        return calendar
    }()

    private static let wardClockFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "HH:mm"
        formatter.timeZone = wardCalendar.timeZone
        return formatter
    }()

    private static let wardDateTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "d MMM HH:mm"
        formatter.timeZone = wardCalendar.timeZone
        return formatter
    }()

    static func wardClockTime(_ date: Date) -> String {
        wardClockFormatter.string(from: date)
    }

    static func wardDateTime(_ date: Date) -> String {
        wardDateTimeFormatter.string(from: date)
    }

    var fluidBalanceLinkID: String { "\(id).vitals.fluidBalance" }

    var lengthOfStay: Int {
        let calendar = Patient.wardCalendar
        let start = calendar.startOfDay(for: icuAdmissionDate)
        let now = calendar.startOfDay(for: Patient.demoReferenceDate)
        return calendar.dateComponents([.day], from: start, to: now).day ?? 0
    }

    var lengthOfStayDisplay: String {
        "ICU Day \(lengthOfStay)"
    }
}

struct HandoverSummaries: Codable, Hashable {
    let situation: String?
    let background: String?
    let assessment: String?
    let recommendation: String?
}

struct Allergy: Codable, Hashable {
    let substance: String
    let reaction: String
}

struct RelatedBackground: Codable, Hashable {
    let pastMedicalHistory: [String]
    let presentingComplaint: String
    let socialHistory: [String]
    let relevantContext: [String]
}

struct VitalSign: Identifiable, Codable, Hashable {
    let id: String
    let label: String
    let value: String
    let unit: String
    let status: VitalStatus
    let timestamp: Date

    let history: [Double]

    let trend: Trend

    var historyMin: Double? { history.min() }
    var historyMax: Double? { history.max() }

    var rangeDisplay: String {
        guard let minimum = historyMin, let maximum = historyMax else { return "" }
        return "\(formatNumber(minimum)) – \(formatNumber(maximum))"
    }

    private func formatNumber(_ number: Double) -> String {
        if number.truncatingRemainder(dividingBy: 1) == 0 {
            return String(Int(number))
        }
        return String(format: "%.1f", number)
    }
}

struct Infusion: Identifiable, Codable, Hashable {
    let id: String
    let drugName: String
    let dose: String
    let route: String
    let purpose: String
    let isHighAlert: Bool
}

struct Medication: Identifiable, Codable, Hashable {
    let id: String
    let drugName: String
    let dose: String
    let route: String
    let frequency: String
    let purpose: String
    let isHighAlert: Bool
    let notes: String
}

struct FluidBalance: Codable, Hashable {
    struct Period: Codable, Hashable {
        let label: String
    }

    let period: Period
    let intakeMl: Int
    let outputMl: Int
    let netMl: Int
    let intake: [FluidEntry]
    let outputs: [FluidEntry]
    var urineRateMlPerKgHr: Double?
}

struct FluidEntry: Codable, Hashable {
    let label: String
    let millilitres: Int

    enum CodingKeys: String, CodingKey {
        case label
        case millilitres = "mL"
    }
}

struct LineAccess: Identifiable, Codable, Hashable {
    let id: String
    let type: String
    let location: String
}

struct LabResult: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let value: String
    let unit: String
    let status: VitalStatus
    let trend: Trend?
    var previousValue: String?
    var previousTimestamp: Date?
    var target: [Double]?
    var baseline: Double?
}

struct SystemAssessment: Identifiable, Codable, Hashable {
    let id: String
    let system: BodySystem
    let summary: String
    let concerns: [String]
}

struct PlanItem: Identifiable, Codable, Hashable {
    let id: String
    let task: String
    let dueTime: Date?
    let priority: Priority
}

struct FamilyInfo: Codable, Hashable {
    let primaryContact: String
    let presentAtBedside: Bool
    let notes: String
}

struct EscalationInfo: Codable, Hashable {
    let mainConcerns: [String]
    let triggers: [String]
    let escalateTo: String
}
