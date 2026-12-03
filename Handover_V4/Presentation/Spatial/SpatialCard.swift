import SwiftUI

struct SpatialCardView: View {
    @Environment(AppModel.self) private var appModel

    let poiName: String
    let patient: Patient

    private let defaultCardWidth: CGFloat = 360
    private let mediumCardWidth: CGFloat = 480
    private let wideCardWidth: CGFloat = 620
    private let systemsCardWidth: CGFloat = 760
    private let roomCompactWidth: CGFloat = 260
    private let roomCardGap: CGFloat = 16

    var body: some View {
        if poiName == ClinicalCard.basicInformationName {
            PatientHeaderView(patient: patient)
                .dashboardCardSurface(cornerRadius: 16)
                .frame(width: appModel.isOrbitActive ? 720 : 480)
        } else if let card = ClinicalCard(rawValue: poiName) {
            if appModel.isOrbitActive {
                if appModel.orbit.state.expandedCard == card {
                    card.view(for: patient)
                        .frame(width: expandedWidth(for: card))
                } else {
                    CompactSpatialCard(card: card, isExpanded: false)
                        .frame(width: defaultCardWidth)
                }
            } else {
                roomCard(card, patient: patient)
            }
        } else {
            UnknownPOIView(poiName: poiName)
                .frame(width: defaultCardWidth)
        }
    }

    /// The compact title stays where it is and the full card opens below it.
    @ViewBuilder
    private func roomCard(_ card: ClinicalCard, patient: Patient) -> some View {
        let isExpanded = appModel.isCardExpanded(card.rawValue)
        ExpandBelowTitleLayout(gap: roomCardGap) {
            CompactSpatialCard(card: card, isExpanded: isExpanded,
                               showsLinkSource: !isExpanded && appModel.hasLinkSource(on: card))
                .frame(width: roomCompactWidth)
                .linkableCardTitle()
            if isExpanded {
                card.view(for: patient)
                    .frame(width: expandedWidth(for: card))
            }
        }
        .linkableCardRoot(card.rawValue)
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
    let card: ClinicalCard
    let isExpanded: Bool
    var showsLinkSource = false

    var body: some View {
        HStack(spacing: 12) {
            SBARBadgeView(group: card.group)

            Text(card.title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(DashboardTheme.foreground)
                .lineLimit(1)
                .minimumScaleFactor(0.78)

            Spacer(minLength: 8)

            Image(systemName: isExpanded ? "chevron.up.circle.fill" : "chevron.down.circle")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(isExpanded ? DashboardTheme.accent : DashboardTheme.secondary)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .dashboardCardSurface(cornerRadius: 16)
        .overlay {
            if showsLinkSource {
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(DashboardTheme.accent, lineWidth: 2)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
        .hoverEffect()
        .accessibilityAddTraits(isExpanded ? .isSelected : [])
    }
}

/// Places the title at the centre and the expanded card below it. A room card attachment is centred on its
/// point of interest, so the layout reserves matching empty space above the title to keep the title from moving
/// when the card opens. A measured spacer would lag a frame and make the title jump.
private struct ExpandBelowTitleLayout: Layout {
    let gap: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        guard let title = sizes.first else { return .zero }
        let content = sizes.dropFirst().first
        let width = max(title.width, content?.width ?? 0)
        let below = content.map { $0.height + gap } ?? 0
        return CGSize(width: width, height: title.height + 2 * below)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let titleView = subviews.first else { return }
        let title = titleView.sizeThatFits(.unspecified)
        titleView.place(at: CGPoint(x: bounds.midX, y: bounds.midY), anchor: .center,
                        proposal: ProposedViewSize(title))
        guard subviews.count > 1 else { return }
        let contentView = subviews[1]
        let content = contentView.sizeThatFits(.unspecified)
        contentView.place(at: CGPoint(x: bounds.midX, y: bounds.midY + title.height / 2 + gap), anchor: .top,
                          proposal: ProposedViewSize(content))
    }
}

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
