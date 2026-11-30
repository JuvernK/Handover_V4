import SwiftUI

enum SBARGroup: String, CaseIterable, Identifiable {
    case situation = "s"
    case background = "b"
    case assessment = "a"
    case recommendation = "r"

    var id: String { rawValue }

    var letter: String { rawValue.uppercased() }

    var title: String {
        switch self {
        case .situation: return "Situation"
        case .background: return "Background"
        case .assessment: return "Assessment"
        case .recommendation: return "Recommendation"
        }
    }

    var color: Color {
        switch self {
        case .situation: return DashboardTheme.accent
        case .background: return DashboardTheme.normal
        case .assessment: return DashboardTheme.warning
        case .recommendation: return DashboardTheme.critical
        }
    }

    var poiNames: [String] {
        ClinicalCard.allCases.filter { $0.group == self }.map(\.rawValue)
    }
}

struct SBARBadgeView: View {
    let group: SBARGroup

    var body: some View {
        Text(group.letter)
            .font(.system(size: 13, weight: .bold))
            .foregroundStyle(group.color)
            .frame(width: 26, height: 26)
            .background(group.color.opacity(0.16), in: RoundedRectangle(cornerRadius: 8))
            .overlay {
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(group.color.opacity(0.65), lineWidth: 1)
            }
            .accessibilityLabel("\(group.letter) card")
    }
}
