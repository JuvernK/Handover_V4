import SwiftUI

struct SpatialCardView: View {
    @Environment(AppModel.self) private var appModel

    let poiName: String
    let patient: Patient

    private let defaultCardWidth: CGFloat = 360
    private let mediumCardWidth: CGFloat = 480
    private let wideCardWidth: CGFloat = 620
    private let basicInformationCardWidth: CGFloat = 720
    private let systemsCardWidth: CGFloat = 760
    private let immersiveCardScale: CGFloat = 1.5

    var body: some View {
        cardContent
            .scaleEffect(appModel.presentationMode == .orbit ? 1 : immersiveCardScale)
    }

    @ViewBuilder
    private var cardContent: some View {
        if poiName == ClinicalCard.basicInformationName {
            PatientHeaderView(patient: patient)
                .dashboardCardSurface(cornerRadius: 16)
                .frame(width: basicInformationCardWidth)
        } else if let card = ClinicalCard(rawValue: poiName) {
            if appModel.isCardExpanded(poiName) {
                card.view(for: patient)
                    .frame(width: expandedWidth(for: card))
            } else {
                CompactSpatialCard(title: card.title, badge: card.group)
                    .frame(width: defaultCardWidth)
            }
        } else {
            UnknownPOIView(poiName: poiName)
                .frame(width: defaultCardWidth)
        }
    }

    private func expandedWidth(for card: ClinicalCard) -> CGFloat {
        if card == .systems { return systemsCardWidth }
        switch card.itemCount(for: patient) {
        case ..<5: return defaultCardWidth
        case 5..<8: return mediumCardWidth
        default: return wideCardWidth
        }
    }
}

private extension ClinicalCard {
    @ViewBuilder
    func view(for patient: Patient) -> some View {
        switch self {
        case .situation: SituationCard(patient: patient)
        case .background: RelatedBackgroundCard(patient: patient)
        case .vitals: VitalsCard(patient: patient)
        case .infusions: InfusionsCard(patient: patient)
        case .lines: LinesAccessCard(patient: patient)
        case .labs: LabsCard(patient: patient)
        case .systems: SystemsAssessmentCard(patient: patient)
        case .plan: PlanCard(patient: patient)
        case .escalation: EscalationCard(patient: patient)
        }
    }

    func itemCount(for patient: Patient) -> Int {
        switch self {
        case .situation: patient.escalation.displayed.mainConcerns.count
        case .background:
            patient.relatedBackground.displayed.pastMedicalHistory.count
                + patient.relatedBackground.displayed.socialHistory.count
                + patient.relatedBackground.displayed.relevantContext.count
        case .vitals: patient.vitals.count
        case .infusions: patient.infusions.count
        case .lines: patient.displayedLines.count
        case .labs: patient.abnormalLabs.count
        case .systems: patient.systems.count
        case .plan: patient.displayedPlan.count
        case .escalation: patient.escalation.displayed.mainConcerns.count + patient.escalation.displayed.triggers.count
        }
    }
}

private struct CompactSpatialCard: View {
    let title: String
    let badge: SBARGroup

    var body: some View {
        HStack(spacing: 12) {
            SBARBadgeView(group: badge)

            Text(title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(DashboardTheme.foreground)
                .lineLimit(1)
                .minimumScaleFactor(0.78)

            Spacer(minLength: 8)

            Image(systemName: "chevron.up.circle.fill")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(DashboardTheme.secondary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .dashboardCardSurface(cornerRadius: 16)
        .hoverEffect()
    }
}

// MARK: - Fallback for unrecognised POIs

/// Shown when the POI name matches no ClinicalCard.
/// Helps debugging when RCP names drift out of sync with code.
private struct UnknownPOIView: View {
    let poiName: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "questionmark.circle")
                    .foregroundStyle(.orange)
                Text("Unknown POI")
                    .font(.headline)
            }

            Text("\"\(poiName)\"")
                .font(.system(.body, design: .monospaced))
                .foregroundStyle(.secondary)

            Text("No dashboard section matches this name. Check the POI name in Reality " +
                "Composer Pro against ClinicalCard.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .glassBackgroundEffect(in: .rect(cornerRadius: 16))
    }
}
