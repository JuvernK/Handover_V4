import SwiftUI

struct SpatialCardView: View {
    @Environment(AppModel.self) private var appModel

    let poiName: String
    let patient: Patient

    private let defaultCardWidth: CGFloat = 360
    private let mediumCardWidth: CGFloat = 480
    private let wideCardWidth: CGFloat = 620
    private let systemsCardWidth: CGFloat = 760

    var body: some View {
        if poiName == ClinicalCard.basicInformationName {
            PatientHeaderView(patient: patient)
                .dashboardCardSurface(cornerRadius: 16)
                .frame(width: appModel.isOrbitActive ? 720 : 480)
        } else if let card = ClinicalCard(rawValue: poiName) {
            if appModel.isOrbitActive, appModel.orbit.state.expandedCard == card {
                card.view(for: patient)
                    .frame(width: expandedWidth(for: card))
            } else {
                CompactSpatialCard(card: card, isSelected: appModel.selectedRoomCard == card)
                    .frame(width: appModel.isOrbitActive ? defaultCardWidth : 260)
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

struct SpatialCardDetailsView: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.dismissWindow) private var dismissWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let patient = appModel.patient, let card = appModel.roomCardForReading {
                Text("\(patient.name) · \(patient.bedNumber)")
                    .font(.headline)
                    .foregroundStyle(DashboardTheme.foreground)
                    .padding(20)
                    .accessibilityIdentifier("spatial-reading-patient")
                Divider()
                ScrollView {
                    card.view(for: patient)
                        .padding(20)
                }
                .accessibilityIdentifier("spatial-reading-\(card.id)")
                .id(card)
            }
        }
        .frame(minWidth: 520, minHeight: 360)
        .onAppear { appModel.isSpatialDetailsVisible = true }
        .onDisappear { appModel.isSpatialDetailsVisible = false }
        .onChange(of: appModel.roomCardForReading, initial: true) { _, card in
            if card == nil { dismissWindow(id: HandoverWindow.spatialDetails.rawValue) }
        }
    }
}

extension OpenWindowAction {
    func selectRoomCard(_ card: ClinicalCard, in appModel: AppModel) {
        if appModel.roomCardForReading == card, !appModel.isSpatialDetailsVisible {
            self(id: HandoverWindow.spatialDetails.rawValue)
        }
        appModel.selectRoomCard(card)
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
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 12) {
            SBARBadgeView(group: card.group)

            Text(card.title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(DashboardTheme.foreground)
                .lineLimit(1)
                .minimumScaleFactor(0.78)

            Spacer(minLength: 8)

            Image(systemName: isSelected ? "checkmark.circle.fill" : "chevron.right.circle")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(isSelected ? DashboardTheme.accent : DashboardTheme.secondary)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .dashboardCardSurface(cornerRadius: 16)
        .hoverEffect()
        .accessibilityAddTraits(isSelected ? .isSelected : [])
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
